package main

import (
	"archive/zip"
	"context"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"syscall"
	"testing"
	"time"
)

func buildApplyFixture(t *testing.T, c Config, root string) (string, string) {
	t.Helper()
	archive := filepath.Join(root, "app.zip")
	file, err := os.Create(archive)
	if err != nil {
		t.Fatal(err)
	}
	writer := zip.NewWriter(file)
	for _, name := range installedNames(c) {
		f, err := writer.Create(name)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := f.Write([]byte("new")); err != nil {
			t.Fatal(err)
		}
	}
	if err := writer.Close(); err != nil {
		t.Fatal(err)
	}
	if err := file.Close(); err != nil {
		t.Fatal(err)
	}
	return archive, c.Name + ".exe"
}

func TestWindowsRunningImage(t *testing.T) {
	// The installed helper itself is still executing during a replacement.
	if filepath.Base(os.Args[0]) == "DraculaUpdater.exe" {
		_, _ = os.Stdout.Write([]byte{1})
		_, _ = io.Copy(io.Discard, os.Stdin)
		return
	}
	c := Config{Name: "Demo", Version: "1.0.0"}
	dest := t.TempDir()
	archive, _ := buildApplyFixture(t, c, t.TempDir())
	for _, name := range installedNames(c) {
		writeUpdateFile(t, filepath.Join(dest, name), "previous")
	}
	image := filepath.Join(dest, "DraculaUpdater.exe")
	binary, err := os.ReadFile(os.Args[0])
	if err != nil {
		t.Fatal(err)
	}
	if err := os.WriteFile(image, binary, 0700); err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithTimeout(context.Background(), 20*time.Second)
	defer cancel()
	child := exec.CommandContext(ctx, image, "-test.run=^TestWindowsRunningImage$")
	ready, err := child.StdoutPipe()
	if err != nil {
		t.Fatal(err)
	}
	input, err := child.StdinPipe()
	if err != nil {
		t.Fatal(err)
	}
	if err := child.Start(); err != nil {
		t.Fatal(err)
	}
	defer func() {
		_ = input.Close()
		if err := child.Wait(); err != nil {
			t.Error(err)
		}
	}()
	var signal [1]byte
	if _, err := io.ReadFull(ready, signal[:]); err != nil || signal[0] != 1 {
		t.Fatalf("helper did not start: %v", err)
	}
	tx, err := stageRelease(c, "1.1.0", dest, archive, t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	if err := tx.Apply(); err != nil {
		t.Fatal(err)
	}
	expectUpdateFile(t, image, "new")
	if err := tx.Rollback(); err != nil {
		t.Fatal(err)
	}
	if info, err := os.Stat(image); err != nil || info.Size() != int64(len(binary)) {
		t.Fatal("running image was not restored")
	}
}

func TestWindowsLockedReplacement(t *testing.T) {
	c := Config{Name: "Monitor", WebView: true, Version: "1.0.0"}
	dest := t.TempDir()
	archive, _ := buildApplyFixture(t, c, t.TempDir())
	for _, name := range installedNames(c) {
		writeUpdateFile(t, filepath.Join(dest, name), "previous")
	}
	signed := c
	signed.Signed = true
	if _, err := stageRelease(signed, "1.1.0", dest, archive, t.TempDir()); err == nil {
		t.Fatal("accepted unsigned binary on signed installation")
	}
	native := c
	native.WebView = false
	if _, err := stageRelease(native, "1.1.0", dest, archive, t.TempDir()); err == nil {
		t.Fatal("accepted change in managed WebView files")
	}
	tx, err := stageRelease(c, "1.1.0", dest, archive, t.TempDir())
	if err != nil {
		t.Fatal(err)
	}
	// Hold an existing file without FILE_SHARE_DELETE. Windows should reject
	// its rename after the executable has already moved to the backup.
	name, err := syscall.UTF16PtrFromString(filepath.Join(dest, "WebView2Loader.dll"))
	if err != nil {
		t.Fatal(err)
	}
	handle, err := syscall.CreateFile(name, syscall.GENERIC_READ, syscall.FILE_SHARE_READ, nil, syscall.OPEN_EXISTING, 0, 0)
	if err != nil {
		t.Fatal(err)
	}
	defer syscall.CloseHandle(handle)
	if err := tx.Apply(); err == nil || !tx.finished || tx.NeedsRecovery() {
		t.Fatalf("expected complete rollback after locked file: %v", err)
	}
	for _, name := range installedNames(c) {
		expectUpdateFile(t, filepath.Join(dest, name), "previous")
	}
}

func TestWindowsAuthenticode(t *testing.T) {
	sdk := os.Getenv("ProgramFiles(x86)")
	if sdk == "" {
		t.Skip("Windows SDK not installed")
	}
	candidates, err := filepath.Glob(filepath.Join(sdk, "Windows Kits", "10", "bin", "*", "x64", "signtool.exe"))
	if err != nil {
		t.Fatal(err)
	}
	if len(candidates) == 0 {
		t.Skip("Windows SDK signing tools not installed")
	}
	if err := verifyAuthenticode(candidates[len(candidates)-1]); err != nil {
		t.Fatal(err)
	}
}
