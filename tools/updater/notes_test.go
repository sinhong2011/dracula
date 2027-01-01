package main

import (
	"bytes"
	"encoding/json"
	"fmt"
	"os"
	"path/filepath"
	"slices"
	"strings"
	"testing"
	"time"
)

func (f feedFixture) withNotes(t *testing.T, changelog string) []byte {
	t.Helper()
	path := filepath.Join(filepath.Dir(f.keyPath), "CHANGELOG.md")
	if err := os.WriteFile(path, []byte(changelog), 0600); err != nil {
		t.Fatal(err)
	}
	c := f.config
	c.Version = "1.10.0"
	if err := signReleaseWithChangelog(c, f.keyPath, f.zipPath, f.feedPath, time.Now().Add(time.Hour), path); err != nil {
		t.Fatal(err)
	}
	return mustReadFeedFile(t, f.feedPath)
}

func TestChangelogRoundTrip(t *testing.T) {
	f := newFeedFixture(t)
	current := "### 問題修正\n- 修正分頁 🌕\n- Fast & light\n\n~~~md\n## 0.0.2\n~~~"
	text := "# Notes\n## [Unreleased]\nDraft\n## 2.0.0\nFuture\n## [1.10.0] - 2026-12-31\n\n" + current +
		"\n\n## 1.2.1\nOld\n## 1.9.9\nPrevious\n## References\nLinks"
	metadata := f.withNotes(t, "\ufeff"+strings.ReplaceAll(text, "\n", "\r\n"))
	c := f.host(t, metadata, f.payload)
	r, err := fetchRelease(t.Context(), c)
	if err != nil {
		t.Fatal(err)
	}
	want := []ReleaseNote{{"1.9.9", "Previous"}, {"1.2.1", "Old"}}
	if r.Notes != current || !slices.Equal(r.History, want) {
		t.Fatalf("unexpected notes %q or history %+v", r.Notes, r.History)
	}
	for _, original := range []string{"問題修正", "Previous", "1.9.9"} {
		changed := bytes.Replace(metadata, []byte(original), []byte("1.9.8"), 1)
		if _, err := fetchRelease(t.Context(), f.host(t, changed, nil)); err == nil {
			t.Errorf("accepted modified notes field %s", original)
		}
	}
	r.History[0].Notes = "Replaced"
	if err = downloadRelease(t.Context(), c, r, filepath.Join(t.TempDir(), "rejected.zip"), nil); err == nil {
		t.Fatal("accepted a change after checking the offer")
	}
}

func TestNoChangelogPreservesManifest(t *testing.T) {
	f := newFeedFixture(t)
	var e releaseEnvelope
	if err := json.Unmarshal(f.metadata, &e); err != nil {
		t.Fatal(err)
	}
	if bytes.Contains(f.metadata, []byte("\"notes\"")) || bytes.Contains(f.metadata, []byte("\"history\"")) {
		t.Fatal("legacy manifest acquired optional fields")
	}
	c := f.config
	c.Version = e.Release.Version
	expires := time.Unix(e.Release.Expires, 0)
	if err := signReleaseWithChangelog(c, f.keyPath, f.zipPath, f.feedPath, expires, ""); err != nil {
		t.Fatal(err)
	}
	if !bytes.Equal(f.metadata, mustReadFeedFile(t, f.feedPath)) {
		t.Fatal("manifest changed without an opt-in changelog")
	}
}

func TestChangelogHistoryBudget(t *testing.T) {
	f := newFeedFixture(t)
	text := "## 1.10.0\nNow\n"
	for i := range 25 {
		text += fmt.Sprintf("## 1.8.%d\nEarlier %d\n", i, i)
	}
	raw := f.withNotes(t, text)
	r, err := fetchRelease(t.Context(), f.host(t, raw, nil))
	if err != nil || len(r.History) != 20 || r.History[0].Version != "1.8.24" || r.History[19].Version != "1.8.5" {
		t.Fatalf("unexpected history %+v, %v", r.History, err)
	}

	// Escaping ampersands expands an 8192-byte section to 49152 bytes.
	// Keep the complete newest entries and never skip ahead to a smaller one.
	heavy := strings.Repeat("&", 8192)
	text = "## 1.10.0\n" + heavy + "\n## 1.9.0\nLatest\n## 1.8.0\n" + heavy + "\n## 1.7.0\nTiny"
	raw = f.withNotes(t, text)
	r, err = fetchRelease(t.Context(), f.host(t, raw, nil))
	if err != nil || len(raw) > maxFeedBytes || r.Notes != heavy || !slices.Equal(r.History, []ReleaseNote{{"1.9.0", "Latest"}}) {
		t.Fatalf("failed to bound %d-byte envelope: %v", len(raw), err)
	}
}

func TestChangelogRefusesInvalidInput(t *testing.T) {
	f := newFeedFixture(t)
	path := filepath.Join(t.TempDir(), "CHANGELOG.md")
	sign := func(src, dest string) error {
		return signReleaseWithChangelog(f.config, f.keyPath, f.zipPath, dest, time.Now().Add(time.Hour), src)
	}
	for _, src := range []string{path, filepath.Dir(path)} {
		if sign(src, f.feedPath) == nil {
			t.Fatalf("accepted absent file or directory %q", src)
		}
	}
	const valid = "## 1.9.8\nCurrent\n"
	for name, text := range map[string]string{
		"missing":        "## [Unreleased]\nNot yet\n## 1.9.7\nPrevious",
		"empty":          "## 1.9.8\n \n\n## 1.9.7\nOld",
		"empty history":  valid + "## 1.9.7\n\n",
		"duplicate":      valid + "## [1.9.8]\nDuplicate",
		"version":        valid + "## 1.09.7\nOld",
		"date":           "## [1.9.8] - 2025-02-29\nCurrent",
		"bracket":        valid + "## [1.9.7\nOld",
		"fence":          valid + "~~~\n## 1.9.7\n",
		"control":        valid + "\x00",
		"bidi":           valid + "\u202e",
		"utf8":           valid + "\xff",
		"too many bytes": valid + strings.Repeat("字", 2731),
		"oversized file": strings.Repeat("x", maxChangelogBytes) + "\n" + valid,
	} {
		if err := os.WriteFile(path, []byte(text), 0600); err != nil {
			t.Fatal(err)
		}
		if sign(path, f.feedPath) == nil {
			t.Fatalf("accepted %s", name)
		}
	}
	if err := os.WriteFile(path, []byte(valid), 0600); err != nil {
		t.Fatal(err)
	}
	if sign(path, path) == nil || string(mustReadFeedFile(t, path)) != valid {
		t.Fatal("signing overwrote the changelog")
	}
	link := path + ".link"
	if err := os.Symlink(path, link); err == nil && sign(link, f.feedPath) == nil {
		t.Fatal("accepted a symbolic link")
	}
	if !bytes.Equal(f.metadata, mustReadFeedFile(t, f.feedPath)) {
		t.Fatal("a failed sign changed the published feed")
	}
}
