package main

import (
	"archive/zip"
	"os"
	"path/filepath"
	"testing"
)

func TestUpdateArchiveRestrictions(t *testing.T) {
	files := func(name string, mode os.FileMode, size uint64) *zip.File {
		f := &zip.File{}
		f.Name = name
		f.UncompressedSize64 = size
		f.SetMode(mode)
		return f
	}
	valid := files("app.exe", 0644, 20)
	validEntries := map[string]bool{"app.exe": true}
	if err := checkArchive(&zip.Reader{File: []*zip.File{valid}}, validEntries); err != nil {
		t.Fatal(err)
	}
	for label, entries := range map[string][]*zip.File{
		"duplicate":  {valid, valid},
		"missing":    {},
		"extra":      {valid, files("unrelated", 0644, 1)},
		"traversal":  {valid, files("../escape", 0644, 1)},
		"absolute":   {valid, files("/abs", 0644, 1)},
		"link":       {files("app.exe", os.ModeSymlink|0777, 3)},
		"oversized":  {files("app.exe", 0644, 1<<30+1)},
		"empty":      {files("app.exe", 0644, 0)},
		"wrong type": {files("app.exe", os.ModeDir|0755, 0)},
	} {
		t.Run(label, func(t *testing.T) {
			if err := checkArchive(&zip.Reader{File: entries}, validEntries); err == nil {
				t.Fatal("archive accepted")
			}
		})
	}
}

func writeUpdateFile(t *testing.T, filename, value string) {
	t.Helper()
	if err := os.MkdirAll(filepath.Dir(filename), 0700); err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(filename, []byte(value), 0600); err != nil {
		t.Fatal(err)
	}
}
func expectUpdateFile(t *testing.T, filename, value string) {
	t.Helper()
	got, err := os.ReadFile(filename)
	if err != nil || string(got) != value {
		t.Fatalf("%s got %q (%v), want %q", filename, got, err, value)
	}
}

func TestInstalledReplacement(t *testing.T) {
	c := Config{ID: "com.example.monitor", Name: "Monitor 測試", Version: "1.0.0", WebView: true}
	root := t.TempDir()
	archive, marker := buildApplyFixture(t, c, root)
	for _, kind := range []string{"rollback", "commit", "partial", "conflict", "recovery"} {
		t.Run(kind, func(t *testing.T) {
			dest := t.TempDir()
			names := installedNames(c)
			for _, name := range names {
				filename := name
				if bundleTarget {
					filename = marker
				}
				writeUpdateFile(t, filepath.Join(dest, filename), "previous")
			}
			personal := filepath.Join(dest, "personal notes.txt")
			writeUpdateFile(t, personal, "keep")
			defer expectUpdateFile(t, personal, "keep")
			work, err := os.MkdirTemp(dest, ".dracula-update-")
			if err != nil {
				t.Fatal(err)
			}
			tx, err := stageRelease(c, "1.1.0", dest, archive, work)
			if err != nil {
				t.Fatal(err)
			}
			filename := filepath.Join(dest, marker)
			expectUpdateFile(t, filename, "previous")
			if tx.Rollback() == nil || tx.Commit() == nil {
				t.Fatal("premature completion")
			}
			if kind == "partial" {
				// Occupy a staged target after preflight. Apply must preserve the
				// existing version and never replace an unrelated directory.
				target := filepath.Join(tx.staged, names[len(names)-1])
				if err := os.Rename(target, target+".moved"); err != nil {
					t.Fatal(err)
				}
				writeUpdateFile(t, filepath.Join(target, "keep"), "unmanaged")
				if tx.Apply() == nil || tx.NeedsRecovery() {
					t.Fatal("invalid replacement was not rejected")
				}
				expectUpdateFile(t, filepath.Join(target, "keep"), "unmanaged")
				expectUpdateFile(t, filename, "previous")
				return
			}
			if kind == "conflict" {
				target := filepath.Join(tx.previous, names[0])
				writeUpdateFile(t, target, "different")
				if tx.Apply() == nil {
					t.Fatal("occupied backup was accepted")
				}
				expectUpdateFile(t, target, "different")
				expectUpdateFile(t, filename, "previous")
				return
			}
			if err := tx.Apply(); err != nil {
				t.Fatal(err)
			}
			if tx.Apply() == nil {
				t.Fatal("replacement applied twice")
			}
			expectUpdateFile(t, filename, "new")
			switch kind {
			case "rollback":
				if err := tx.Rollback(); err != nil {
					t.Fatal(err)
				}
				expectUpdateFile(t, filename, "previous")
			case "commit":
				if err := tx.Commit(); err != nil {
					t.Fatal(err)
				}
				expectUpdateFile(t, filename, "new")
			case "recovery":
				target := filepath.Join(tx.staged, marker)
				writeUpdateFile(t, target, "occupied")
				if tx.Rollback() == nil || !tx.NeedsRecovery() {
					t.Fatal("lost recovery state")
				}
				expectUpdateFile(t, filepath.Join(tx.previous, marker), "previous")
				expectUpdateFile(t, target, "occupied")
				return
			}
			if tx.NeedsRecovery() || tx.Rollback() == nil || tx.Commit() == nil {
				t.Fatal("completed transaction still active")
			}
		})
	}
}
