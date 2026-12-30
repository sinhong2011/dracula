package main

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"testing"
	"time"
)

// Launch the test executable as a child that logs during startup. Logs must
// never be interpreted as a health reply or associated with another process.
func TestMain(m *testing.M) {
	mode := os.Getenv("DRACULA_TEST_STARTUP")
	if mode == "" || os.Getenv("DRACULA_UPDATE_HEALTH") == "" {
		os.Exit(m.Run())
	}
	handle, err := strconv.ParseUint(os.Getenv("DRACULA_UPDATE_PIPE"), 10, 64)
	if err != nil {
		os.Exit(2)
	}
	health := os.NewFile(uintptr(handle), "health")
	fmt.Println("starting up")
	token := os.Getenv("DRACULA_UPDATE_HEALTH")
	switch mode {
	case "hang":
		time.Sleep(10 * time.Second)
	case "wrong":
		token = "unexpected"
	case "exit":
		os.Exit(3)
	}
	fmt.Fprintln(health, "dracula-ready", token)
	health.Close()
	fmt.Println("session ready")
	os.Exit(0)
}

func TestLaunchReadiness(t *testing.T) {
	self, err := os.Executable()
	if err != nil {
		t.Fatal(err)
	}
	dir := t.TempDir()
	for _, mode := range []string{"ready", "wrong", "exit", "hang"} {
		t.Setenv("DRACULA_TEST_STARTUP", mode)
		timeout := 5 * time.Second
		if mode == "hang" {
			timeout = 150 * time.Millisecond
		}
		err := launch(self, dir, timeout, true)
		if (err == nil) != (mode == "ready") {
			t.Fatalf("%s: unexpected health result: %v", mode, err)
		}
	}
}

func TestConfigurationIdentity(t *testing.T) {
	c := newFeedFixture(t).config
	parse := func(c Config) error {
		raw, err := json.Marshal(c)
		if err != nil {
			t.Fatal(err)
		}
		_, err = parseConfig(base64.StdEncoding.EncodeToString(raw))
		return err
	}
	if err := parse(c); err != nil {
		t.Fatal(err)
	}
	for _, name := range []string{"../escape", "DraculaUpdater", "uninstall", "a\\b", "name.", ""} {
		next := c
		next.Name = name
		if parse(next) == nil {
			t.Fatalf("accepted %q", name)
		}
	}
	if _, err := parseConfig("invalid"); err == nil {
		t.Fatal("invalid configuration")
	}
}

func TestUpdateExclusionAndState(t *testing.T) {
	c := newFeedFixture(t).config
	c.ID += fmt.Sprintf(".pid%d", os.Getpid())
	dir := t.TempDir()
	unlock, err := acquireUpdateLock(dir, c)
	if err != nil {
		t.Fatal(err)
	}
	if closeSecond, err := acquireUpdateLock(dir, c); err == nil {
		closeSecond()
		t.Fatal("allowed two simultaneous installations")
	}
	unlock()
	unlock, err = acquireUpdateLock(dir, c)
	if err != nil {
		t.Fatal(err)
	}
	defer unlock()
	state, err := statePath(dir, c)
	if err != nil {
		t.Fatal(err)
	}
	other, err := statePath(dir+"-other", c)
	if err != nil || other == state {
		t.Fatal("installations share rollback state")
	}
	record := filepath.Join(dir, "state", "app.failed")
	for _, v := range []string{"1.1.0", "1.2.0"} {
		if err = rememberFailure(record, v); err != nil {
			t.Fatal(err)
		}
		if got, err := os.ReadFile(record); err != nil || string(got) != v {
			t.Fatal("failed version not persisted")
		}
	}
}
