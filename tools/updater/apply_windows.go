package main

import (
	"archive/zip"
	"fmt"
	"os"
	"path/filepath"
	"syscall"
	"unsafe"
)

const bundleTarget = false

func installedNames(c Config) []string {
	names := []string{c.Name + ".exe", "DraculaUpdater.exe", "Dracula-LICENSE.txt"}
	if c.WebView {
		names = append(names, "WebView2Loader.dll", "WebView2-LICENSE.txt", "WebView2-NOTICE.txt")
	}
	return names
}

func invalidFile(info os.FileInfo) bool {
	data, ok := info.Sys().(*syscall.Win32FileAttributeData)
	return !ok || data.FileAttributes&syscall.FILE_ATTRIBUTE_REPARSE_POINT != 0 ||
		(!info.IsDir() && data.FileAttributes&syscall.FILE_ATTRIBUTE_READONLY != 0)
}

func extractPlatform(c Config, _ string, z *zip.Reader, dest string) error {
	expected := make(map[string]bool)
	for _, name := range installedNames(c) {
		expected[name] = true
	}
	if err := checkArchive(z, expected); err != nil {
		return err
	}
	for _, entry := range z.File {
		out, err := os.OpenFile(filepath.Join(dest, entry.Name), os.O_WRONLY|os.O_CREATE|os.O_EXCL, 0600)
		if err != nil {
			return err
		}
		err = copyMember(out, entry)
		if err == nil {
			err = out.Sync()
		}
		closeErr := out.Close()
		if err != nil {
			return err
		}
		if closeErr != nil {
			return closeErr
		}
	}
	if c.Signed {
		for _, name := range []string{c.Name + ".exe", "DraculaUpdater.exe"} {
			if err := verifyAuthenticode(filepath.Join(dest, name)); err != nil {
				return err
			}
		}
	}
	return nil
}

// Apply Windows' Authenticode policy in addition to the pinned release key.
// WINTRUST_ACTION_GENERIC_VERIFY_V2, WTD_UI_NONE, WTD_CHOICE_FILE.
// https://learn.microsoft.com/windows/win32/api/wintrust/nf-wintrust-winverifytrust
func verifyAuthenticode(path string) error {
	var system [syscall.MAX_PATH]uint16
	directory := syscall.NewLazyDLL("kernel32.dll").NewProc("GetSystemDirectoryW")
	n, _, err := directory.Call(uintptr(unsafe.Pointer(&system[0])), uintptr(len(system)))
	if n == 0 || n >= uintptr(len(system)) {
		return fmt.Errorf("system directory unavailable: %w", err)
	}
	library, err := syscall.LoadDLL(filepath.Join(syscall.UTF16ToString(system[:n]), "wintrust.dll"))
	if err != nil {
		return err
	}
	defer library.Release()
	verify, err := library.FindProc("WinVerifyTrust")
	if err != nil {
		return err
	}
	filename, err := syscall.UTF16PtrFromString(path)
	if err != nil {
		return err
	}
	action := syscall.GUID{Data1: 0x00aac56b, Data2: 0xcd44, Data3: 0x11d0, Data4: [8]byte{0x8c, 0xc2, 0, 0xc0, 0x4f, 0xc2, 0x95, 0xee}}
	file := struct {
		size    uint32
		path    *uint16
		handle  syscall.Handle
		subject *syscall.GUID
	}{path: filename}
	file.size = uint32(unsafe.Sizeof(file))
	policy := struct {
		size                   uint32
		callback, client       uintptr
		ui, revocation, choice uint32
		info                   unsafe.Pointer
		action                 uint32
		state                  syscall.Handle
		url                    *uint16
		flags, context         uint32
		settings               uintptr
	}{ui: 2, choice: 1, info: unsafe.Pointer(&file)}
	policy.size = uint32(unsafe.Sizeof(policy))
	status, _, _ := verify.Call(^uintptr(0), uintptr(unsafe.Pointer(&action)), uintptr(unsafe.Pointer(&policy)))
	if status != 0 {
		return fmt.Errorf("Authenticode verification failed for %s (0x%x)", filepath.Base(path), uint32(status))
	}
	return nil
}
