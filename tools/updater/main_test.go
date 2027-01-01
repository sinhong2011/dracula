package main

import (
	"encoding/base64"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"strconv"
	"strings"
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

func TestOfferIncludesOnlyUninstalledVersionsAndOneFrame(t *testing.T) {
	f := newFeedFixture(t)
	text := "## 1.10.0\nNew\nrestart\nprogress 100\n## 1.9.9\n修正\n## 1.9.8\nInstalled\n## 1.4.0\nOld"
	cfg := f.host(t, f.withNotes(t, text), f.payload)
	r, err := fetchRelease(t.Context(), cfg)
	if err != nil {
		t.Fatal(err)
	}
	for installed, want := range map[string]string{
		"1.9.8": `[{"version":"1.9.9","notes":"修正"}]`,
		"1.9.9": "[]",
	} {
		line, err := offerLine(r, installed)
		if err != nil || strings.ContainsAny(line, "\n\r") ||
			line != `offer {"version":"1.10.0","notes":"New\nrestart\nprogress 100","history":`+want+"}" {
			t.Fatalf("unexpected result for %s: %q (%v)", installed, line, err)
		}
	}
	old := f.host(t, f.metadata, f.payload)
	legacy, err := fetchRelease(t.Context(), old)
	if err != nil {
		t.Fatal(err)
	}
	if got, err := offerLine(legacy, old.Version); err != nil || got != `offer {"version":"1.10.0","notes":"","history":[]}` {
		t.Fatalf("legacy manifest check failed %s (%v)", got, err)
	}
}

func TestOfflineUpdateChoices(t *testing.T) {
	now := time.Now()
	state := filepath.Join(t.TempDir(), "app.failed")
	if err := rememberFailure(state, "2.0.0"); err != nil {
		t.Fatal(err)
	}
	for _, args := range [][]string{
		nil, {"skip"}, {"skip", "1.0.0"}, {"skip", "0.9.0"}, {"skip", "01.0.0"}, {"skip", "2.0.1", "1"},
		{"remind", "2.0.1", "-1"}, {"remind", "2.0.1", "0"}, {"remind", "2.0.1", "01"},
		{"remind", "2.0.1", "2592001"}, {"reset", "2.0.1"},
	} {
		if writeChoice(state, "1.0.0", args, now) == nil {
			t.Fatalf("accepted %v", args)
		}
	}
	for _, tc := range []struct {
		args []string
		want string
	}{
		{[]string{"skip", "2.0.1"}, "skipped"},
		{[]string{"remind", "2.0.1", "2592000"}, "deferred"},
		{[]string{"reset"}, ""},
	} {
		if err := writeChoice(state, "1.0.0", tc.args, now); err != nil {
			t.Fatal(err)
		}
		got, _, err := preferenceStatus(state, "2.0.1", now)
		if err != nil || got != tc.want {
			t.Fatalf("choice %v: %s, %v", tc.args, got, err)
		}
		if string(mustReadFeedFile(t, state)) != "2.0.0" {
			t.Fatal("rollback block removed")
		}
	}
}
