package main

import (
	"errors"
	"fmt"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"strconv"
	"strings"
	"syscall"
	"time"
	"unsafe"
)

func attachHealthPipe(cmd *exec.Cmd, pipe *os.File) error {
	handle := syscall.Handle(pipe.Fd())
	if err := syscall.SetHandleInformation(handle, syscall.HANDLE_FLAG_INHERIT, syscall.HANDLE_FLAG_INHERIT); err != nil {
		return err
	}
	cmd.SysProcAttr = &syscall.SysProcAttr{AdditionalInheritedHandles: []syscall.Handle{handle}}
	cmd.Env = append(cmd.Env, "DRACULA_UPDATE_PIPE="+strconv.FormatUint(uint64(handle), 10))
	return nil
}

// Share the installer mutex. Its lifetime, rather than thread ownership,
// excludes a second update or setup operation for the same application.
func acquireUpdateLock(_ string, c Config) (func(), error) {
	name, err := syscall.UTF16PtrFromString(`Local\Dracula.` + c.ID)
	if err != nil {
		return nil, err
	}
	create := syscall.NewLazyDLL("kernel32.dll").NewProc("CreateMutexW")
	handle, _, err := create.Call(0, 0, uintptr(unsafe.Pointer(name)))
	if handle == 0 {
		return nil, err
	}
	closeLock := func() { syscall.CloseHandle(syscall.Handle(handle)) }
	if errors.Is(err, syscall.ERROR_ALREADY_EXISTS) {
		closeLock()
		return nil, errors.New("installer or update already running")
	}
	return closeLock, nil
}

func watchParent(pid int) (func(time.Duration) error, func(), error) {
	handle, err := syscall.OpenProcess(syscall.SYNCHRONIZE, false, uint32(pid))
	if err != nil {
		return nil, nil, err
	}
	return func(timeout time.Duration) error {
		status, err := syscall.WaitForSingleObject(handle, uint32(timeout/time.Millisecond))
		if err != nil {
			return err
		}
		if status != syscall.WAIT_OBJECT_0 {
			return errors.New("app is still running")
		}
		return nil
	}, func() { syscall.CloseHandle(handle) }, nil
}

func registrationValue(k syscall.Handle, name string) string {
	n, _ := syscall.UTF16PtrFromString(name)
	var typ uint32
	var buf [1024]uint16
	size := uint32(len(buf) * 2)
	if syscall.RegQueryValueEx(k, n, nil, &typ, (*byte)(unsafe.Pointer(&buf[0])), &size) != nil || typ != syscall.REG_SZ {
		return ""
	}
	return syscall.UTF16ToString(buf[:])
}

// Do not turn a portable app into an installed app. Update only the matching
// per-user NSIS entry and leave the original uninstall identity unchanged.
func updateRegistration(c Config, dir, version string) error {
	name, _ := syscall.UTF16PtrFromString(`Software\Microsoft\Windows\CurrentVersion\Uninstall\` + c.ID)
	var k syscall.Handle
	err := syscall.RegOpenKeyEx(syscall.HKEY_CURRENT_USER, name, 0, syscall.KEY_QUERY_VALUE|syscall.KEY_SET_VALUE|syscall.KEY_WOW64_32KEY, &k)
	if errors.Is(err, syscall.ERROR_FILE_NOT_FOUND) {
		return nil
	}
	if err != nil {
		return err
	}
	defer syscall.RegCloseKey(k)
	if registrationValue(k, "DraculaApp") != c.Name || registrationValue(k, "DraculaUpdater") != "1" ||
		!strings.EqualFold(filepath.Clean(registrationValue(k, "InstallLocation")), filepath.Clean(dir)) {
		return nil
	}
	field, _ := syscall.UTF16PtrFromString("DisplayVersion")
	data, err := syscall.UTF16FromString(version)
	if err != nil {
		return err
	}
	set := syscall.NewLazyDLL("advapi32.dll").NewProc("RegSetValueExW")
	status, _, _ := set.Call(uintptr(k), uintptr(unsafe.Pointer(field)), 0, syscall.REG_SZ, uintptr(unsafe.Pointer(&data[0])), uintptr(len(data)*2))
	if status != 0 {
		return fmt.Errorf("update app registration: %w", syscall.Errno(status))
	}
	return nil
}

// Windows can keep a running helper's executable locked even after a rename.
// Only delegate removal of that one old image, never a caller-selected tree.
func cleanWork(dir, work string) {
	if os.RemoveAll(work) == nil {
		return
	}
	old := filepath.Join(work, "previous", "DraculaUpdater.exe")
	if checkEntry(old, false) != nil {
		return
	}
	next := exec.Command(filepath.Join(dir, "DraculaUpdater.exe"), "finish", filepath.Base(work), strconv.Itoa(os.Getpid()))
	next.SysProcAttr = &syscall.SysProcAttr{HideWindow: true, CreationFlags: 0x08000000}
	if next.Start() == nil {
		_ = next.Process.Release()
	}
}

func finishCleanup(dir string, args []string) error {
	if len(args) != 3 || !regexp.MustCompile(`^\.dracula-update-[0-9]+$`).MatchString(args[1]) || args[2] != strconv.Itoa(os.Getppid()) {
		return errors.New("invalid cleanup request")
	}
	if wait, closeWatch, err := watchParent(os.Getppid()); err == nil {
		defer closeWatch()
		if err = wait(20 * time.Second); err != nil {
			return err
		}
	} else if !errors.Is(err, syscall.Errno(87)) {
		return err
	}
	work := filepath.Join(dir, args[1])
	prev := filepath.Join(work, "previous")
	file := filepath.Join(prev, "DraculaUpdater.exe")
	for _, path := range []string{dir, work, prev, file} {
		if err := checkEntry(path, path != file); err != nil {
			return err
		}
	}
	for _, path := range []string{file, prev, work} {
		if err := os.Remove(path); err != nil {
			return err
		}
	}
	return nil
}
