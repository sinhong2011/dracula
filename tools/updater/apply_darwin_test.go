package main

import (
	"os"
	"os/exec"
	"path/filepath"
	"testing"
)

func buildApplyFixture(t *testing.T, c Config, root string) (string, string) {
	t.Helper()
	call := func(exe string, args ...string) {
		t.Helper()
		if out, err := exec.Command(exe, args...).CombinedOutput(); err != nil {
			t.Fatalf("%s %v: %v %s", exe, args, err, out)
		}
	}
	archive := filepath.Join(root, "app.zip")
	app := c.Name + ".app"
	pkg := filepath.Join(root, "payload")
	bundle := filepath.Join(pkg, app)
	contents := filepath.Join(bundle, "Contents")
	marker := filepath.Join(app, "Contents", "Resources", "Dracula-LICENSE.txt")
	writeUpdateFile(t, filepath.Join(pkg, marker), "new")
	writeUpdateFile(t, filepath.Join(pkg, "Dracula-LICENSE.txt"), "new")
	writeUpdateFile(t, filepath.Join(contents, "Info.plist"),
		"<plist version=\"1.0\"><dict>"+
			"<key>CFBundleExecutable</key><string>"+c.Name+"</string>"+
			"<key>CFBundleIdentifier</key><string>"+c.ID+"</string>"+
			"<key>CFBundleVersion</key><string>1.1.0</string>"+
			"<key>CFBundleShortVersionString</key><string>1.1.0</string>"+
			"<key>CFBundlePackageType</key><string>APPL</string>"+
			"</dict></plist>")
	source := filepath.Join(root, "main.c")
	writeUpdateFile(t, source, "int main(void){return 0;}")
	helper := filepath.Join(contents, "Helpers", "DraculaUpdater")
	exe := filepath.Join(contents, "MacOS", c.Name)
	for _, filename := range []string{helper, exe} {
		if err := os.MkdirAll(filepath.Dir(filename), 0700); err != nil {
			t.Fatal(err)
		}
		call("/usr/bin/clang", source, "-o", filename)
	}
	call("/usr/bin/codesign", "--force", "--sign", "-", helper)
	call("/usr/bin/codesign", "--force", "--sign", "-", bundle)
	call("/usr/bin/xattr", "-w", "org.dracula.test", "preserve", filepath.Join(pkg, marker))
	call("/usr/bin/ditto", "-c", "-k", "--sequesterRsrc", pkg, archive)
	return archive, marker
}

func TestMacBundleIdentity(t *testing.T) {
	c := Config{ID: "com.example.monitor", Name: "Monitor", Version: "1.0.0"}
	archive, marker := buildApplyFixture(t, c, t.TempDir())
	dest := t.TempDir()
	writeUpdateFile(t, filepath.Join(dest, marker), "previous")
	tx, err := stageRelease(c, "1.1.0", dest, archive, t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	attr, err := exec.Command("/usr/bin/xattr", "-p", "org.dracula.test", filepath.Join(tx.staged, marker)).Output()
	if err != nil || string(attr) != "preserve\n" {
		t.Fatalf("AppleDouble metadata was lost: %q %v", attr, err)
	}
	for _, label := range []string{"id", "version", "signing"} {
		t.Run(label, func(t *testing.T) {
			bad := c
			version := "1.1.0"
			switch label {
			case "id":
				bad.ID = "com.example.other"
			case "version":
				version = "1.2.0"
			case "signing":
				bad.Signed = true
			}
			if _, err := stageRelease(bad, version, dest, archive, t.TempDir()); err == nil {
				t.Fatal("untrusted application staged")
			}
			expectUpdateFile(t, filepath.Join(dest, marker), "previous")
		})
	}
}
