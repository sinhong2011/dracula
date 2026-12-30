package main

import (
	"archive/zip"
	"errors"
	"fmt"
	"io"
	"io/fs"
	"os"
	"path/filepath"
	"strings"
)

// Keep a short list of owned names. In particular, never replace an entire
// directory containing another portable app, settings or the user's documents.
type transaction struct {
	dest, staged, previous string
	names                  []string
	checked                map[string]os.FileInfo
	saved, installed       int
	applied, finished      bool
}

func stageRelease(c Config, targetVersion, installDir, archivePath, workDir string) (*transaction, error) {
	if c.Name == "" || c.Name == "." || c.Name == ".." || !filepath.IsLocal(c.Name) ||
		strings.ContainsAny(c.Name, "/\\:\x00") || strings.EqualFold(c.Name, "DraculaUpdater") ||
		strings.EqualFold(c.Name, "Uninstall") {
		return nil, errors.New("invalid application name")
	}
	for _, root := range []string{installDir, workDir} {
		if !filepath.IsAbs(root) {
			return nil, errors.New("expected an absolute directory")
		}
		if err := checkEntry(root, true); err != nil {
			return nil, err
		}
	}
	if err := checkEntry(archivePath, false); err != nil {
		return nil, err
	}
	tx := &transaction{
		dest: installDir, staged: filepath.Join(workDir, "staged"),
		previous: filepath.Join(workDir, "previous"), names: installedNames(c),
		checked: make(map[string]os.FileInfo),
	}
	if len(tx.names) == 0 {
		return nil, errors.New("unsupported update platform")
	}
	if err := os.Mkdir(tx.staged, 0700); err != nil {
		return nil, err
	}
	if err := os.Mkdir(tx.previous, 0700); err != nil {
		return nil, err
	}
	archive, err := zip.OpenReader(archivePath)
	if err != nil {
		return nil, err
	}
	defer archive.Close()
	if len(archive.File) == 0 || len(archive.File) > 96 {
		return nil, errors.New("unexpected update archive file count")
	}
	if err := extractPlatform(c, targetVersion, &archive.Reader, tx.staged); err != nil {
		return nil, err
	}
	if err := tx.preflight(); err != nil {
		return nil, err
	}
	return tx, nil
}

func checkEntry(filename string, dir bool) error {
	info, err := os.Lstat(filename)
	if err != nil {
		return err
	}
	if invalidFile(info) || info.IsDir() != dir || !dir && !info.Mode().IsRegular() {
		return fmt.Errorf("unexpected file type at %q", filename)
	}
	return nil
}

// Limit total expansion and read every file to its authenticated length, also
// checking the ZIP checksum. Paths, entry types and counts are checked before
// extraction. Only generated package contents, including known directories,
// are accepted; an extra file is never an implicit new installation target.
func checkArchive(z *zip.Reader, expected map[string]bool) error {
	remaining := uint64(1 << 30)
	seen := make(map[string]bool)
	for _, f := range z.File {
		name := strings.TrimSuffix(f.Name, "/")
		dir := name != f.Name
		_, allowed := expected[f.Name]
		if !allowed || seen[f.Name] || !fs.ValidPath(name) || strings.ContainsAny(name, "\\:\x00") ||
			dir != f.Mode().IsDir() || (!dir && !f.Mode().IsRegular()) ||
			f.Mode()&(os.ModeSetuid|os.ModeSetgid|os.ModeSticky|os.ModeSymlink) != 0 ||
			f.Flags&1 != 0 || (f.Method != zip.Store && f.Method != zip.Deflate) ||
			dir != (f.UncompressedSize64 == 0) || f.UncompressedSize64 > remaining {
			return fmt.Errorf("invalid update archive entry %q", f.Name)
		}
		remaining -= f.UncompressedSize64
		seen[f.Name] = true
	}
	for name, required := range expected {
		if required && !seen[name] {
			return fmt.Errorf("missing update file %q", name)
		}
	}
	return nil
}

func copyMember(out io.Writer, f *zip.File) error {
	in, err := f.Open()
	if err != nil {
		return err
	}
	defer in.Close()
	n, err := io.Copy(out, io.LimitReader(in, int64(f.UncompressedSize64)+1))
	if err != nil {
		return err
	}
	if n != int64(f.UncompressedSize64) {
		return errors.New("invalid update entry length")
	}
	return nil
}

func (t *transaction) preflight() error {
	for _, root := range []string{t.dest, t.previous, t.staged} {
		if err := checkEntry(root, true); err != nil {
			return err
		}
	}
	for _, name := range t.names {
		for _, dir := range []string{t.dest, t.staged} {
			path := filepath.Join(dir, name)
			if err := checkEntry(path, bundleTarget); err != nil {
				return err
			}
			info, err := os.Stat(path)
			if err != nil {
				return err
			}
			if old := t.checked[path]; old != nil {
				if !os.SameFile(old, info) || old.Size() != info.Size() || !old.ModTime().Equal(info.ModTime()) {
					return fmt.Errorf("update target changed after staging: %s", name)
				}
			} else {
				t.checked[path] = info
			}
		}
		if _, err := os.Lstat(filepath.Join(t.previous, name)); !os.IsNotExist(err) {
			return fmt.Errorf("previous version already present for %q", name)
		}
	}
	return nil
}

func (t *transaction) move(name, from, to string) error {
	src, dst := filepath.Join(from, name), filepath.Join(to, name)
	if err := checkEntry(src, bundleTarget); err != nil {
		return err
	}
	if _, err := os.Lstat(dst); !os.IsNotExist(err) {
		return fmt.Errorf("occupied update destination %q", dst)
	}
	return os.Rename(src, dst)
}

func (t *transaction) Apply() error {
	if t.applied || t.finished || t.saved != 0 {
		return errors.New("update transaction has already run")
	}
	if err := t.preflight(); err != nil {
		return err
	}
	for _, name := range t.names {
		if err := t.move(name, t.dest, t.previous); err != nil {
			return errors.Join(err, t.restore())
		}
		t.saved++
	}
	for _, name := range t.names {
		if err := t.move(name, t.staged, t.dest); err != nil {
			return errors.Join(err, t.restore())
		}
		t.installed++
	}
	t.applied = true
	return nil
}

// Restore every independent file even when one of the moves fails. If a
// lock prevents full recovery, the caller retains the previous directory.
func (t *transaction) restore() error {
	t.finished = true
	var failure error
	for i := t.installed - 1; i >= 0; i-- {
		failure = errors.Join(failure, t.move(t.names[i], t.dest, t.staged))
	}
	for i := t.saved - 1; i >= 0; i-- {
		failure = errors.Join(failure, t.move(t.names[i], t.previous, t.dest))
	}
	if failure == nil {
		t.saved, t.installed = 0, 0
	}
	return failure
}

func (t *transaction) NeedsRecovery() bool { return t.saved != 0 }

func (t *transaction) Rollback() error {
	if !t.applied || t.finished {
		return errors.New("no active replacement to roll back")
	}
	return t.restore()
}

// The caller owns the work directory and its backups. On Windows the old
// updater image can remain locked until this process exits.
func (t *transaction) Commit() error {
	if !t.applied || t.finished {
		return errors.New("no active replacement to commit")
	}
	t.finished = true
	t.saved = 0
	return nil
}
