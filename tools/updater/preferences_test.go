package main

import (
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"
)

func expectPreference(t *testing.T, state, version string, now time.Time, want string) {
	t.Helper()
	got, _, err := preferenceStatus(state, version, now)
	if err != nil || got != want {
		t.Fatalf("preference for %s at %v = %q, %v, want %q", version, now, got, err, want)
	}
}

func TestPreferenceLifecycle(t *testing.T) {
	state := filepath.Join(t.TempDir(), "settings", "install.failed")
	now := time.Date(2026, 1, 20, 7, 15, 1, 350000000, time.FixedZone("UTC+8", 8*3600))
	const version = "1.5.2"
	expectPreference(t, state, version, now, "")
	if err := clearPreference(state); err != nil {
		t.Fatal(err)
	}
	if err := rememberFailure(state, "1.5.0"); err != nil {
		t.Fatal(err)
	}
	if err := savePreference(state, version, 0, now); err != nil {
		t.Fatal(err)
	}
	expectPreference(t, state, version, now.AddDate(1, 0, 0), "skipped")
	expectPreference(t, state, "1.5.3", now, "")
	expectPreference(t, state, "1.5.1", now, "")
	for _, seconds := range []int64{1, 86400, maxReminderSeconds} {
		if err := savePreference(state, version, seconds, now); err != nil {
			t.Fatal(err)
		}
		end := now.UTC().Add(time.Duration(seconds) * time.Second)
		expectPreference(t, state, version, now, "deferred")
		expectPreference(t, state, version, end.Add(-time.Nanosecond), "deferred")
		expectPreference(t, state, version, end, "")
		for _, left := range []time.Duration{time.Second, time.Nanosecond, time.Duration(seconds) * time.Second} {
			status, remaining, err := preferenceStatus(state, version, end.Add(-left))
			if status != "deferred" || remaining != int64((left+time.Second-1)/time.Second) || err != nil {
				t.Fatalf("relaunch with %s remaining: %s %d %v", left, status, remaining, err)
			}
		}
		expectPreference(t, state, version, now.Add(-time.Hour), "")
		expectPreference(t, state, "1.5.3", now, "")
	}
	if err := savePreference(state, "1.5.3", 0, now); err != nil {
		t.Fatal(err)
	}
	expectPreference(t, state, "1.5.3", now, "skipped")
	expectPreference(t, state, version, now, "")
	if err := clearPreference(state); err != nil {
		t.Fatal(err)
	}
	expectPreference(t, state, "1.5.3", now, "")
	if got, err := os.ReadFile(state); err != nil || string(got) != "1.5.0" {
		t.Fatalf("rollback record changed: %q, %v", got, err)
	}
	if files, err := os.ReadDir(filepath.Dir(state)); err != nil || len(files) != 1 {
		t.Fatalf("unexpected leftover files: %v, %v", files, err)
	}
}

func TestPreferenceIdentityAndStorage(t *testing.T) {
	base := t.TempDir()
	t.Setenv("APPDATA", base)
	t.Setenv("HOME", base)
	t.Setenv("XDG_CONFIG_HOME", base)
	path := func(dir, app, channel string) string {
		t.Helper()
		state, err := statePath(dir, Config{ID: app, Channel: channel})
		if err != nil || !strings.HasPrefix(state, base+string(os.PathSeparator)) {
			t.Fatalf("expected isolated state: %q, %v", state, err)
		}
		return state
	}
	now := time.Now()
	state := path("first", "test.app", "stable")
	if err := savePreference(state, "2.2.0", 0, now); err != nil {
		t.Fatal(err)
	}
	record := strings.TrimSuffix(state, ".failed") + ".preferences.json"
	if info, err := os.Stat(record); err != nil || info.Size() > maxPreferenceBytes ||
		runtime.GOOS != "windows" && info.Mode().Perm()&0077 != 0 {
		t.Fatalf("invalid stored file: %v, %v", info, err)
	}
	expectPreference(t, path("first", "test.app", "stable"), "2.2.0", now, "skipped")
	expectPreference(t, path("other", "test.app", "stable"), "2.2.0", now, "")
	expectPreference(t, path("first", "another.app", "stable"), "2.2.0", now, "")
	expectPreference(t, path("first", "test.app", "preview"), "2.2.0", now, "")
}

func TestPreferenceInvalidWritesPreservePriorChoice(t *testing.T) {
	state := filepath.Join(t.TempDir(), "app.failed")
	now := time.Now()
	if err := savePreference(state, "1.1.0", 1800, now); err != nil {
		t.Fatal(err)
	}
	for _, tc := range []struct {
		version string
		seconds int64
	}{
		{"", 0}, {"1.01.0", 0}, {"65536.0.0", 0}, {"1.2.3\n", 0},
		{"1.1.0", -1}, {"1.1.0", maxReminderSeconds + 1},
	} {
		if err := savePreference(state, tc.version, tc.seconds, now); err == nil {
			t.Fatalf("accepted invalid choice %+v", tc)
		}
		expectPreference(t, state, "1.1.0", now, "deferred")
	}
}

func TestPreferenceReadErrorsAndReset(t *testing.T) {
	state := filepath.Join(t.TempDir(), "app.failed")
	path := preferencePath(state)
	now := time.Now()
	const prefix = `{"version":"2.2.0","saved":"2025-01-01T00:00:00Z"`
	for _, bad := range []string{
		"", "null", prefix + "}", prefix + `,"seconds":null}`,
		prefix + `,"seconds":90,"seconds":0}`, prefix + `,"seconds":0}{}`,
		prefix + `,"seconds":-1}`, prefix + `,"seconds":2592001}`,
		prefix + `,"seconds":0}` + strings.Repeat(" ", maxPreferenceBytes),
	} {
		if err := os.WriteFile(path, []byte(bad), 0600); err != nil {
			t.Fatal(err)
		}
		if got, _, err := preferenceStatus(state, "2.2.0", now); got != "" || err == nil {
			t.Fatalf("invalid preferences returned %q, %v", got, err)
		}
	}
	if err := clearPreference(state); err != nil {
		t.Fatal(err)
	}
	if err := os.Mkdir(path, 0700); err != nil {
		t.Fatal(err)
	}
	if got, _, err := preferenceStatus(state, "2.2.0", now); got != "" || err == nil {
		t.Fatal("read non-regular preferences")
	}
	if clearPreference(state) == nil || savePreference(state, "2.2.0", 0, now) == nil {
		t.Fatal("replaced non-regular preferences")
	}
}
