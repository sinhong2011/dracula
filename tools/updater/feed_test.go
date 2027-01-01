package main

import (
	"archive/zip"
	"bytes"
	"context"
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"fmt"
	"net/http"
	"net/http/httptest"
	"os"
	"path/filepath"
	"runtime"
	"strings"
	"testing"
	"time"
)

type feedFixture struct {
	config                     Config
	keyPath, zipPath, feedPath string
	metadata, payload          []byte
}

func mustReadFeedFile(t *testing.T, p string) []byte {
	t.Helper()
	data, err := os.ReadFile(p)
	if err != nil {
		t.Fatal(err)
	}
	return data
}

func newFeedFixture(t *testing.T) feedFixture {
	t.Helper()
	folder := t.TempDir()
	f := feedFixture{
		keyPath:  filepath.Join(folder, "private.key"),
		zipPath:  filepath.Join(folder, "測試 Demo-1.10.0.zip"),
		feedPath: filepath.Join(folder, "stable.json"),
	}
	pub, err := generateKeys(f.keyPath)
	if err != nil {
		t.Fatal(err)
	}
	f.config = Config{
		ID: "dev.dracula.test", Name: "測試 Demo", Version: "1.10.0", Channel: "stable",
		Feed: "https://example.invalid/releases/stable.json", PublicKey: pub, WebView: true, Signed: true,
	}
	var archive bytes.Buffer
	out := zip.NewWriter(&archive)
	file, err := out.CreateHeader(&zip.FileHeader{Name: "test.txt", Method: zip.Store})
	if err != nil {
		t.Fatal(err)
	}
	if _, err = file.Write(bytes.Repeat([]byte("data"), 32768)); err != nil {
		t.Fatal(err)
	}
	if err = out.Close(); err != nil {
		t.Fatal(err)
	}
	f.payload = archive.Bytes()
	if err = os.WriteFile(f.zipPath, f.payload, 0600); err != nil {
		t.Fatal(err)
	}
	if err = signRelease(f.config, f.keyPath, f.zipPath, f.feedPath, time.Now().Add(time.Hour)); err != nil {
		t.Fatal(err)
	}
	f.metadata = mustReadFeedFile(t, f.feedPath)
	f.config.Version = "1.9.8"
	return f
}

func (f feedFixture) host(t *testing.T, metadata, payload []byte) Config {
	t.Helper()
	s := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/releases/stable.json":
			w.Header().Set("Content-Type", "application/json")
			w.Write(metadata)
		case "/releases/" + filepath.Base(f.zipPath):
			// Streaming without a Content-Length forces runtime size checks.
			w.WriteHeader(http.StatusOK)
			w.(http.Flusher).Flush()
			w.Write(payload)
		default:
			http.NotFound(w, r)
		}
	}))
	t.Cleanup(s.Close)
	c := f.config
	c.Feed = s.URL + "/releases/stable.json"
	return c
}

func TestFeedRoundTrip(t *testing.T) {
	f := newFeedFixture(t)
	c := f.host(t, f.metadata, f.payload)
	r, err := fetchRelease(t.Context(), c)
	if err != nil {
		t.Fatal(err)
	}
	if r.Version != "1.10.0" || r.File != filepath.Base(f.zipPath) || r.Size != int64(len(f.payload)) {
		t.Fatal("unexpected release")
	}
	dest := filepath.Join(t.TempDir(), "download.zip")
	prev := -1
	if err = downloadRelease(t.Context(), c, r, dest, func(percent int) {
		if (prev == -1 && percent != 0) || percent <= prev || percent > 100 {
			t.Fatalf("progress %d after %d", percent, prev)
		}
		prev = percent
	}); err != nil {
		t.Fatal(err)
	}
	if prev != 100 || !bytes.Equal(mustReadFeedFile(t, dest), f.payload) {
		t.Fatal("incomplete download")
	}
	if err = downloadRelease(t.Context(), c, r, dest, nil); err == nil || !bytes.Equal(mustReadFeedFile(t, dest), f.payload) {
		t.Fatal("existing destination must remain untouched")
	}
	r.Version = "2.0.0"
	if err = downloadRelease(t.Context(), c, r, dest+".second", nil); err == nil {
		t.Fatal("accepted mutated release")
	}
}

func TestFeedKeyHandling(t *testing.T) {
	f := newFeedFixture(t)
	raw := mustReadFeedFile(t, f.keyPath)
	if _, err := generateKeys(f.keyPath); err == nil || !bytes.Equal(raw, mustReadFeedFile(t, f.keyPath)) {
		t.Fatal("existing key changed")
	}
	if runtime.GOOS != "windows" {
		info, err := os.Stat(f.keyPath)
		if err != nil || info.Mode().Perm() != 0600 {
			t.Fatal("wrong private key permissions")
		}
	}
	wrong := filepath.Join(t.TempDir(), "wrong")
	if _, err := generateKeys(wrong); err != nil {
		t.Fatal(err)
	}
	future := time.Now().Add(time.Hour)
	for _, test := range []struct {
		key, out string
		expires  time.Time
	}{
		{wrong, f.feedPath, future}, {f.keyPath, f.feedPath, time.Now().Add(-time.Hour)},
		{f.keyPath, f.keyPath, future}, {f.keyPath, f.zipPath, future},
	} {
		if err := signRelease(f.config, test.key, f.zipPath, test.out, test.expires); err == nil {
			t.Fatal("unsafe signing request accepted")
		}
	}
	if !bytes.Equal(raw, mustReadFeedFile(t, f.keyPath)) || !bytes.Equal(f.metadata, mustReadFeedFile(t, f.feedPath)) || !bytes.Equal(f.payload, mustReadFeedFile(t, f.zipPath)) {
		t.Fatal("unexpected source mutation")
	}
	if err := signRelease(f.config, f.keyPath, f.zipPath, f.feedPath, future); err != nil {
		t.Fatal(err)
	}
}

func TestFeedVersions(t *testing.T) {
	for _, bad := range []string{"", "1", "1.2", "1.0.0.1", "0.-1.3", "1.00.1", " 1.3.4", "4.5.6-rc1", "2.65536.3", "1.+2.3", "v1.0.0"} {
		if _, err := compareVersions("1.0.0", bad); err == nil {
			t.Errorf("invalid version accepted %q", bad)
		}
	}
	for _, pair := range [][2]string{{"0.0.0", "0.0.1"}, {"1.2.9", "1.10.0"}, {"1.65535.65535", "2.0.0"}} {
		for _, test := range []struct {
			a, b string
			want int
		}{{pair[0], pair[0], 0}, {pair[0], pair[1], -1}, {pair[1], pair[0], 1}} {
			if got, err := compareVersions(test.a, test.b); err != nil || got != test.want {
				t.Errorf("compare %v: %d, %v", test, got, err)
			}
		}
	}
}

func TestFeedRejectModifiedMetadata(t *testing.T) {
	f := newFeedFixture(t)
	for _, data := range [][]byte{
		bytes.Replace(f.metadata, []byte("1.10.0"), []byte("2.10.0"), 1),
		bytes.Replace(f.metadata, []byte("{"), []byte(`{"extra":true,`), 1),
		bytes.Replace(f.metadata, []byte("{"), []byte(`{"signature":"more",`), 1),
		append(bytes.Clone(f.metadata), f.metadata...),
		bytes.Repeat([]byte("x"), maxFeedBytes+1),
		nil,
	} {
		c := f.host(t, data, nil)
		if _, err := fetchRelease(t.Context(), c); err == nil {
			t.Fatal("accepted unsigned metadata changes")
		}
	}
	c := f.host(t, f.metadata, nil)
	wrong, err := generateKeys(filepath.Join(t.TempDir(), "wrong"))
	if err != nil {
		t.Fatal(err)
	}
	for _, key := range []string{wrong, "bad", c.PublicKey + "\n"} {
		testConfig := c
		testConfig.PublicKey = key
		if _, err = fetchRelease(t.Context(), testConfig); err == nil {
			t.Fatal("accepted bad verification key")
		}
	}
}

func TestFeedRejectMisissuedMetadata(t *testing.T) {
	f := newFeedFixture(t)
	private, err := base64.StdEncoding.DecodeString(strings.TrimSpace(string(mustReadFeedFile(t, f.keyPath))))
	if err != nil {
		t.Fatal(err)
	}
	for _, change := range []func(*Release){
		func(r *Release) { r.ID += "2" }, func(r *Release) { r.Name += "2" }, func(r *Release) { r.Channel = "canary" },
		func(r *Release) { r.OS = "other" }, func(r *Release) { r.Arch = "other" }, func(r *Release) { r.Signed = false },
		func(r *Release) { r.WebView = false }, func(r *Release) { r.Expires = time.Now().Add(-time.Minute).Unix() },
		func(r *Release) { r.File = "../other.zip" }, func(r *Release) { r.File = "https://example.invalid/other.zip" },
		func(r *Release) { r.File = `..\other.zip` }, func(r *Release) { r.File = "%2e%2e%2fother.zip" },
		func(r *Release) { r.Size = 0 }, func(r *Release) { r.Size = maxArchiveBytes + 1 },
		func(r *Release) { r.SHA256 = "abc" }, func(r *Release) { r.Version = "not numeric" },
		func(r *Release) { r.Notes = "   " },
		func(r *Release) { r.Notes = "bad\x1b" },
		func(r *Release) { r.Notes = strings.Repeat("a", maxNoteBytes+1) },
		func(r *Release) { r.History = []ReleaseNote{{"1.9.9", "No current notes"}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{"1.9.9", ""}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{"1.9.9", "\u202e"}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{"1.09.9", "Invalid"}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{r.Version, "Same"}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{"2.0.0", "Newer"}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{"1.8.0", "Old"}, {"1.9.0", "Later"}} },
		func(r *Release) { r.Notes = "Now"; r.History = []ReleaseNote{{"1.8.0", "Old"}, {"1.8.0", "Duplicate"}} },
		func(r *Release) {
			r.Notes = "Now"
			for i := 20; i >= 0; i-- {
				r.History = append(r.History, ReleaseNote{fmt.Sprintf("1.8.%d", i), "Older"})
			}
		},
	} {
		var e releaseEnvelope
		if err = json.Unmarshal(f.metadata, &e); err != nil {
			t.Fatal(err)
		}
		change(&e.Release)
		body, err := json.Marshal(e.Release)
		if err != nil {
			t.Fatal(err)
		}
		e.Signature = base64.StdEncoding.EncodeToString(ed25519.Sign(private, body))
		encoded, err := json.Marshal(e)
		if err != nil {
			t.Fatal(err)
		}
		c := f.host(t, encoded, nil)
		if _, err = fetchRelease(t.Context(), c); err == nil {
			t.Fatalf("bad signed fields accepted: %+v", e.Release)
		}
	}
}

func TestFeedRejectBadDownloads(t *testing.T) {
	f := newFeedFixture(t)
	dest := filepath.Join(t.TempDir(), "download.zip")
	changed := bytes.Clone(f.payload)
	changed[0] ^= 1
	for _, data := range [][]byte{changed, f.payload[:len(f.payload)-1], append(bytes.Clone(f.payload), 0)} {
		c := f.host(t, f.metadata, data)
		r, err := fetchRelease(t.Context(), c)
		if err != nil {
			t.Fatal(err)
		}
		final := false
		if err = downloadRelease(t.Context(), c, r, dest, func(percent int) { final = percent == 100 }); err == nil || final {
			t.Fatal("bad download marked complete")
		}
		if _, err = os.Stat(dest); !os.IsNotExist(err) {
			t.Fatal("bad download left a partial file")
		}
	}
	c := f.host(t, f.metadata, f.payload)
	r, err := fetchRelease(t.Context(), c)
	if err != nil {
		t.Fatal(err)
	}
	ctx, cancel := context.WithCancel(t.Context())
	defer cancel()
	if err = downloadRelease(ctx, c, r, dest, func(int) { cancel() }); err == nil {
		t.Fatal("cancelled download marked complete")
	}
	if _, err = os.Stat(dest); !os.IsNotExist(err) {
		t.Fatal("cancelled download left a file")
	}
}

func TestFeedURLPolicy(t *testing.T) {
	for _, good := range []string{"https://example.invalid/feed.json", "http://127.0.0.1:1234/latest", "http://[::1]:7777/latest"} {
		if _, err := feedURL(good); err != nil {
			t.Errorf("rejected %s: %v", good, err)
		}
	}
	for _, bad := range []string{"http://example.invalid/feed", "http://localhost/feed", "http://127.0.0.1.example.invalid/feed",
		"file:///tmp/feed", "https://user:pass@example.invalid/feed", "https://example.invalid/../feed",
		"https://example.invalid/dir%2Ffeed", "https://example.invalid/a%5cb", "https://example.invalid/feed?key",
		"https://example.invalid:0/feed", "https://example.invalid:65536/feed", "https://example.invalid:/feed",
		"https://example.invalid/feed#fragment", "https://example.invalid/"} {
		if _, err := feedURL(bad); err == nil {
			t.Errorf("accepted %s", bad)
		}
	}
	f := newFeedFixture(t)
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/valid":
			w.Write(f.metadata)
		case "/payload":
			w.Write(f.payload)
		case "/redirect":
			http.Redirect(w, r, "/valid", http.StatusFound)
		default:
			http.Redirect(w, r, "/payload", http.StatusTemporaryRedirect)
		}
	}))
	defer server.Close()
	c := f.config
	c.Feed = server.URL + "/redirect"
	if _, err := fetchRelease(t.Context(), c); err == nil {
		t.Fatal("followed feed redirect")
	}
	c.Feed = server.URL + "/valid"
	r, err := fetchRelease(t.Context(), c)
	if err != nil {
		t.Fatal(err)
	}
	if err = downloadRelease(t.Context(), c, r, filepath.Join(t.TempDir(), "archive"), nil); err == nil {
		t.Fatal("followed archive redirect")
	}
}

func TestFeedHTTPFailures(t *testing.T) {
	f := newFeedFixture(t)
	server := httptest.NewServer(http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		switch r.URL.Path {
		case "/stable.json":
			w.Write(f.metadata)
		case "/encoded":
			w.Header().Set("Content-Encoding", "gzip")
			w.Write(f.metadata)
		case "/partial":
			w.WriteHeader(http.StatusPartialContent)
			w.Write(f.metadata)
		case "/huge":
			w.Header().Set("Content-Length", "65537")
			w.Write(f.metadata)
		default:
			w.Header().Set("Content-Length", "1")
			w.Write([]byte("x"))
		}
	}))
	defer server.Close()
	c := f.config
	for _, suffix := range []string{"/encoded", "/partial", "/huge"} {
		c.Feed = server.URL + suffix
		if _, err := fetchRelease(t.Context(), c); err == nil {
			t.Fatal("unexpected HTTP response accepted", suffix)
		}
	}
	c.Feed = server.URL + "/stable.json"
	r, err := fetchRelease(t.Context(), c)
	if err != nil {
		t.Fatal(err)
	}
	dest := filepath.Join(t.TempDir(), "download")
	err = downloadRelease(t.Context(), c, r, dest, func(int) {
		t.Fatal("incorrect Content-Length should stop before download")
	})
	if err == nil {
		t.Fatal("accepted length mismatch")
	}
	if _, err = os.Stat(dest); !os.IsNotExist(err) {
		t.Fatal("unexpected output after invalid Content-Length")
	}
}
