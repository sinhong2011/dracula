package main

import (
	"errors"
	"os"
	"os/exec"
	"syscall"
	"time"
)

func attachHealthPipe(cmd *exec.Cmd, pipe *os.File) error {
	cmd.ExtraFiles = []*os.File{pipe}
	cmd.Env = append(cmd.Env, "DRACULA_UPDATE_PIPE=3")
	return nil
}

func acquireUpdateLock(dir string, _ Config) (func(), error) {
	file, err := os.Open(dir)
	if err != nil {
		return nil, err
	}
	if err = syscall.Flock(int(file.Fd()), syscall.LOCK_EX|syscall.LOCK_NB); err != nil {
		file.Close()
		return nil, err
	}
	return func() { file.Close() }, nil
}

func watchParent(pid int) (func(time.Duration) error, func(), error) {
	return func(timeout time.Duration) error {
		end := time.Now().Add(timeout)
		for os.Getppid() == pid {
			if time.Now().After(end) {
				return errors.New("app is still running")
			}
			time.Sleep(50 * time.Millisecond)
		}
		return nil
	}, func() {}, nil
}

func updateRegistration(Config, string, string) error { return nil }
func cleanWork(_ string, work string)                 { _ = os.RemoveAll(work) }
func finishCleanup(string, []string) error            { return errors.New("unexpected command") }
