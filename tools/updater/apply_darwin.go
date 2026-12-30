package main

import (
	"archive/zip"
	"bytes"
	"context"
	"fmt"
	"os"
	"os/exec"
	"path"
	"path/filepath"
	"strings"
	"time"
)

const bundleTarget = true

func installedNames(c Config) []string  { return []string{c.Name + ".app"} }
func invalidFile(info os.FileInfo) bool { return info.Mode()&os.ModeSymlink != 0 }

func macEntries(c Config) map[string]bool {
	app := c.Name + ".app"
	entries := map[string]bool{"Dracula-LICENSE.txt": true}
	for _, leaf := range []string{"Info.plist", "MacOS/" + c.Name, "Helpers/DraculaUpdater",
		"Resources/Dracula-LICENSE.txt", "_CodeSignature/CodeResources"} {
		entries[app+"/Contents/"+leaf] = true
	}
	// ditto may sequester the resource fork and extended attributes of a known
	// file or directory in an AppleDouble companion in __MACOSX.
	for name := range entries {
		if !entries[name] {
			continue
		}
		for p := name; p != "."; p = path.Dir(p) {
			if p != name {
				entries[p+"/"] = false
			}
			entries[path.Join("__MACOSX", path.Dir(p), "._"+path.Base(p))] = false
			entries[path.Join("__MACOSX", path.Dir(p))+"/"] = false
		}
	}
	return entries
}

// Re-emit the checked names and bytes with fresh local headers, excluding
// arbitrary ZIP extra fields. ditto then restores AppleDouble metadata.
func prepareMacZip(z *zip.Reader, filename string) error {
	out, err := os.OpenFile(filename, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	defer out.Close()
	zw := zip.NewWriter(out)
	for _, f := range z.File {
		h := &zip.FileHeader{Name: f.Name, Method: zip.Store}
		if f.Mode().IsDir() {
			h.SetMode(os.ModeDir | 0755)
		} else if f.Mode().Perm()&0111 != 0 {
			h.SetMode(0755)
		} else {
			h.SetMode(0644)
		}
		stream, err := zw.CreateHeader(h)
		if err != nil {
			return err
		}
		if !f.Mode().IsDir() {
			if err := copyMember(stream, f); err != nil {
				return err
			}
		}
	}
	return zw.Close()
}

func extractPlatform(c Config, targetVersion string, z *zip.Reader, dest string) error {
	entries := macEntries(c)
	if err := checkArchive(z, entries); err != nil {
		return err
	}
	safe := filepath.Join(filepath.Dir(dest), "checked.zip")
	if err := prepareMacZip(z, safe); err != nil {
		return err
	}
	defer os.Remove(safe)
	ctx, cancel := context.WithTimeout(context.Background(), 2*time.Minute)
	defer cancel()
	if err := exec.CommandContext(ctx, "/usr/bin/ditto", "-x", "-k", safe, dest).Run(); err != nil {
		return fmt.Errorf("could not extract app: %w", err)
	}
	for filename, required := range entries {
		if required {
			if err := checkEntry(filepath.Join(dest, filename), false); err != nil {
				return err
			}
		}
	}
	app := filepath.Join(dest, c.Name+".app")
	helper := filepath.Join(app, "Contents", "Helpers", "DraculaUpdater")
	for _, exe := range []string{helper, filepath.Join(app, "Contents", "MacOS", c.Name)} {
		info, err := os.Stat(exe)
		if err != nil || info.Mode()&0100 == 0 {
			return fmt.Errorf("not executable: %s", exe)
		}
	}
	// The package uses a three-part numeric bundle version on both keys.
	plist := filepath.Join(app, "Contents", "Info.plist")
	for key, want := range map[string]string{
		"CFBundleExecutable": c.Name, "CFBundleIdentifier": c.ID,
		"CFBundleVersion": targetVersion, "CFBundleShortVersionString": targetVersion, "CFBundlePackageType": "APPL",
	} {
		value, err := exec.CommandContext(ctx, "/usr/bin/plutil", "-extract", key, "raw", "-o", "-", plist).Output()
		if err != nil || string(bytes.TrimSuffix(value, []byte("\n"))) != want {
			return fmt.Errorf("bundle mismatch for %s", key)
		}
	}
	// Developer ID requirement from Apple TN3127. In a development build
	// require structurally valid ad hoc signatures without a signing identity.
	args := []string{"--verify", "--strict"}
	if c.Signed {
		args = append(args, "-R=anchor apple generic and certificate 1[field.1.2.840.113635.100.6.2.6] exists and certificate leaf[field.1.2.840.113635.100.6.1.13] exists")
	}
	for _, signed := range []string{helper, app} {
		if err := exec.CommandContext(ctx, "/usr/bin/codesign", append(args, signed)...).Run(); err != nil {
			return fmt.Errorf("signature check failed for %s: %w", filepath.Base(signed), err)
		}
	}
	return filepath.WalkDir(app, func(p string, d os.DirEntry, err error) error {
		if err != nil {
			return err
		}
		rel, err := filepath.Rel(dest, p)
		if err != nil {
			return err
		}
		if d.IsDir() {
			rel += "/"
		}
		if _, ok := entries[rel]; !ok || strings.HasPrefix(rel, "__MACOSX/") {
			return fmt.Errorf("unexpected bundle entry %q", rel)
		}
		return checkEntry(p, d.IsDir())
	})
}
