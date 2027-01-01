package main

import (
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"os/exec"
	"path/filepath"
	"regexp"
	"runtime"
	"strconv"
	"strings"
	"time"
)

// Supplied by the packaging tool. Installed helpers never read feed settings
// from arguments, adjacent files, or the application page.
var embedded string

func parseConfig(data string) (Config, error) {
	var c Config
	raw, err := base64.StdEncoding.DecodeString(data)
	if err != nil {
		return c, err
	}
	if err = json.Unmarshal(raw, &c); err != nil {
		return c, err
	}
	if len(c.ID) > 96 || !regexp.MustCompile(`^[a-zA-Z0-9-]+(\.[a-zA-Z0-9-]+)+$`).MatchString(c.ID) ||
		!regexp.MustCompile(`^[A-Za-z0-9][A-Za-z0-9_-]{0,39}$`).MatchString(c.Channel) ||
		!regexp.MustCompile(`^[\pL\pN][\pL\pM\pN _.-]{0,79}$`).MatchString(c.Name) ||
		strings.HasSuffix(c.Name, ".") || strings.HasSuffix(c.Name, " ") ||
		strings.EqualFold(c.Name, "DraculaUpdater") || strings.EqualFold(c.Name, "Uninstall") {
		return c, errors.New("invalid update identity, channel or app name")
	}
	if _, err = compareVersions(c.Version, c.Version); err != nil {
		return c, err
	}
	return c, validateFeed(c)
}

func author(args []string) error {
	if len(args) == 2 && args[0] == "keygen" {
		pub, err := generateKeys(args[1])
		if err == nil {
			fmt.Println(pub)
		}
		return err
	}
	if (len(args) == 5 || len(args) == 6) && args[0] == "sign" {
		c, err := parseConfig(args[1])
		if err != nil {
			return err
		}
		var changelog string
		if len(args) == 6 {
			changelog = args[5]
		}
		return signReleaseWithChangelog(c, args[2], args[3], args[4], time.Now().UTC().Add(30*24*time.Hour), changelog)
	}
	if len(args) == 2 && args[0] == "validate" {
		_, err := parseConfig(args[1])
		return err
	}
	return errors.New("expected an update authoring command")
}

func main() {
	if embedded == "" {
		if err := author(os.Args[1:]); err != nil {
			fmt.Fprintln(os.Stderr, err)
			os.Exit(1)
		}
		return
	}
	c, err := parseConfig(embedded)
	if err == nil {
		err = run(c, os.Args[1:])
	}
	if err != nil {
		fmt.Fprintln(os.Stderr, err)
		fmt.Println("error update")
		os.Exit(1)
	}
}

func paths(c Config) (dir, app string, err error) {
	self, err := os.Executable()
	if err != nil {
		return "", "", err
	}
	dir = filepath.Dir(self)
	if runtime.GOOS == "darwin" {
		for range 3 {
			dir = filepath.Dir(dir)
		}
		bundle := filepath.Join(dir, c.Name+".app", "Contents")
		if self != filepath.Join(bundle, "Helpers", "DraculaUpdater") {
			return "", "", errors.New("unexpected bundle path")
		}
		app = filepath.Join(bundle, "MacOS", c.Name)
	} else {
		if !strings.EqualFold(filepath.Base(self), "DraculaUpdater.exe") {
			return "", "", errors.New("unexpected helper name")
		}
		app = filepath.Join(dir, c.Name+".exe")
	}
	st, err := os.Lstat(app)
	if err != nil || !st.Mode().IsRegular() {
		return "", "", errors.New("app executable unavailable")
	}
	return dir, app, nil
}

func statePath(dir string, c Config) (string, error) {
	root, err := os.UserConfigDir()
	if err != nil {
		return "", err
	}
	id := sha256.Sum256([]byte(dir + "\x00" + c.ID + "\x00" + c.Channel))
	return filepath.Join(root, "Dracula", "Updates", hex.EncodeToString(id[:16])+".failed"), nil
}

func rememberFailure(path, version string) error {
	folder := filepath.Dir(path)
	if err := os.MkdirAll(folder, 0700); err != nil {
		return err
	}
	file, err := os.CreateTemp(folder, ".failed-*")
	if err != nil {
		return err
	}
	defer os.Remove(file.Name())
	_, err = file.WriteString(version)
	closeErr := file.Close()
	if err != nil {
		return err
	}
	if closeErr != nil {
		return closeErr
	}
	return os.Rename(file.Name(), path)
}

// Emit only verified release text for versions the user has not installed.
// Keep the original check response for programs using the v1 event API.
func offerLine(r Release, installed string) (string, error) {
	history := make([]ReleaseNote, 0, len(r.History))
	for _, entry := range r.History {
		cmp, err := compareVersions(entry.Version, installed)
		if err != nil {
			return "", err
		}
		if cmp > 0 {
			history = append(history, entry)
		}
	}
	data, err := json.Marshal(struct {
		Version string        `json:"version"`
		Notes   string        `json:"notes"`
		History []ReleaseNote `json:"history"`
	}{r.Version, r.Notes, history})
	if err != nil {
		return "", err
	}
	if len(data)+len("offer ") > maxFeedBytes {
		return "", errors.New("update description too large")
	}
	return "offer " + string(data), nil
}

// User choices are local and work offline. They never grant permission to
// install anything or alter a previous failed-start record.
func writeChoice(state, installed string, args []string, now time.Time) error {
	if len(args) == 1 && args[0] == "reset" {
		return clearPreference(state)
	}
	var seconds int64
	switch {
	case len(args) == 2 && args[0] == "skip":
	case len(args) == 3 && args[0] == "remind":
		n, err := strconv.ParseInt(args[2], 10, 32)
		if err != nil || n <= 0 || strconv.FormatInt(n, 10) != args[2] {
			return errors.New("invalid reminder delay")
		}
		seconds = n
	default:
		return errors.New("expected skip VERSION, remind VERSION SECONDS or reset")
	}
	if cmp, err := compareVersions(args[1], installed); err != nil || cmp <= 0 {
		return errors.New("expected a newer version")
	}
	return savePreference(state, args[1], seconds, now)
}

func run(c Config, args []string) error {
	if len(args) > 0 && args[0] == "finish" {
		dir, _, err := paths(c)
		if err != nil {
			return err
		}
		return finishCleanup(dir, args)
	}
	check := len(args) == 1 && (args[0] == "check" || args[0] == "inspect" || args[0] == "auto")
	choice := len(args) > 0 && (args[0] == "skip" || args[0] == "remind" || args[0] == "reset")
	if !check && !choice && (len(args) != 3 || args[0] != "install") {
		return errors.New("invalid update command")
	}
	dir, app, err := paths(c)
	if err != nil {
		return err
	}
	state, err := statePath(dir, c)
	if err != nil {
		return err
	}
	if !check {
		release, err := acquireUpdateLock(dir, c)
		if err != nil {
			return err
		}
		defer release()
		if choice {
			if err := writeChoice(state, c.Version, args, time.Now()); err != nil {
				return err
			}
			fmt.Println("saved")
			return nil
		}
	}
	ctx, cancel := context.WithTimeout(context.Background(), 30*time.Second)
	defer cancel()
	r, err := fetchRelease(ctx, c)
	if err != nil {
		return fmt.Errorf("check: %w", err)
	}
	newer, err := compareVersions(r.Version, c.Version)
	if err != nil {
		return err
	}
	if newer <= 0 {
		fmt.Println("current")
		return nil
	}
	if failed, e := os.ReadFile(state); e == nil {
		cmp, e := compareVersions(r.Version, string(failed))
		if e != nil {
			return e
		}
		if cmp <= 0 {
			fmt.Println("blocked", r.Version)
			return nil
		}
	} else if !errors.Is(e, os.ErrNotExist) {
		return e
	}
	if check {
		if args[0] == "check" {
			fmt.Println("available", r.Version)
			return nil
		}
		if args[0] == "auto" {
			status, remaining, err := preferenceStatus(state, r.Version, time.Now())
			if err != nil {
				return err
			}
			if status != "" {
				if remaining > 0 {
					fmt.Println(status, r.Version, remaining)
				} else {
					fmt.Println(status, r.Version)
				}
				return nil
			}
		}
		line, err := offerLine(r, c.Version)
		if err != nil {
			return err
		}
		_, err = fmt.Println(line)
		return err
	}
	if args[1] != r.Version {
		return errors.New("release changed since confirmation")
	}
	pid, err := strconv.Atoi(args[2])
	if err != nil || pid <= 1 || pid != os.Getppid() {
		return errors.New("expected calling app process")
	}
	wait, closeWatch, err := watchParent(pid)
	if err != nil {
		return err
	}
	defer closeWatch()

	// Keep staging on the destination volume. Nothing in the installed app
	// changes before the full download and platform validation have succeeded.
	work, err := os.MkdirTemp(dir, ".dracula-update-*")
	if err != nil {
		return err
	}
	keep := false
	defer func() {
		if !keep {
			cleanWork(dir, work)
		}
	}()
	archive := filepath.Join(work, "update.zip")
	download, stop := context.WithTimeout(context.Background(), 10*time.Minute)
	defer stop()
	err = downloadRelease(download, c, r, archive, func(p int) { fmt.Println("progress", p) })
	if err != nil {
		return fmt.Errorf("download: %w", err)
	}
	next := c
	next.Signed = r.Signed
	tx, err := stageRelease(next, r.Version, dir, archive, work)
	if err != nil {
		return fmt.Errorf("stage: %w", err)
	}
	if pid != os.Getppid() {
		return errors.New("app exited before restart")
	}
	original, err := os.Lstat(app)
	if err != nil || !original.Mode().IsRegular() {
		return errors.New("missing original application")
	}
	checksum, err := imageDigest(app)
	if err != nil {
		return err
	}
	resume := func() error {
		info, err := os.Lstat(app)
		if err != nil || !info.Mode().IsRegular() || !os.SameFile(original, info) {
			return errors.New("refusing to reopen a different application")
		}
		digest, err := imageDigest(app)
		if err != nil || digest != checksum {
			return errors.New("original executable changed during restart")
		}
		return launch(app, dir, 25*time.Second, false)
	}
	if _, err = fmt.Println("restart"); err != nil {
		return err
	}
	if err = wait(20 * time.Second); err != nil {
		return err
	}
	// Parent closed its pipe. Report any later failure on stderr only.
	_ = os.Stdout.Close()
	if err = tx.Apply(); err != nil {
		keep = tx.NeedsRecovery()
		if !keep {
			err = errors.Join(err, resume())
		}
		return err
	}
	if err = launch(app, dir, 25*time.Second, true); err != nil {
		failed := rememberFailure(state, r.Version)
		if rollback := tx.Rollback(); rollback != nil {
			keep = true
			return errors.Join(err, failed, rollback)
		}
		return errors.Join(err, failed, resume())
	}
	if err = tx.Commit(); err != nil {
		keep = tx.NeedsRecovery()
		return err
	}
	return updateRegistration(c, dir, r.Version)
}

func imageDigest(path string) (string, error) {
	file, err := os.Open(path)
	if err != nil {
		return "", err
	}
	defer file.Close()
	hash := sha256.New()
	if _, err = io.Copy(hash, file); err != nil {
		return "", err
	}
	return hex.EncodeToString(hash.Sum(nil)), nil
}

// The new process receives a one-time readiness challenge through its private
// environment. Only the process launched here has the write end of this pipe.
func launch(app, dir string, timeout time.Duration, candidate bool) error {
	challenge := make([]byte, 32)
	if _, err := rand.Read(challenge); err != nil {
		return err
	}
	token := hex.EncodeToString(challenge)
	read, write, err := os.Pipe()
	if err != nil {
		return err
	}
	defer read.Close()
	cmd := exec.Command(app)
	cmd.Dir = dir
	cmd.Env = append(cmd.Environ(), "DRACULA_UPDATE_HEALTH="+token)
	if err = attachHealthPipe(cmd, write); err != nil {
		write.Close()
		return err
	}
	err = cmd.Start()
	_ = write.Close()
	if err != nil {
		return err
	}
	ack := make(chan bool, 1)
	go func() {
		expected := "dracula-ready " + token + "\n"
		buf := make([]byte, len(expected))
		_, err := io.ReadFull(read, buf)
		ack <- err == nil && string(buf) == expected
	}()
	select {
	case ok := <-ack:
		if ok {
			return cmd.Process.Release()
		}
	case <-time.After(timeout):
	}
	// Failure to confirm a restored app must not terminate its session.
	if !candidate {
		_ = cmd.Process.Release()
		return errors.New("restored app did not confirm startup")
	}
	_ = cmd.Process.Kill()
	_ = cmd.Wait()
	return errors.New("new app did not acknowledge its first window")
}
