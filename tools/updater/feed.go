package main

// The feed is public. Only a key embedded in the installed helper can authorize
// an update, including its target, version, lifetime and exact archive bytes.
import (
	"bytes"
	"context"
	"crypto/ed25519"
	"crypto/rand"
	"crypto/sha256"
	"encoding/base64"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"os"
	"path"
	"path/filepath"
	"runtime"
	"strconv"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"
)

const (
	releaseFormat   = "dracula.update.v1"
	maxFeedBytes    = 64 << 10
	maxArchiveBytes = 1 << 30
)

type Release struct {
	Format    string        `json:"format"`
	ID        string        `json:"id"`
	Name      string        `json:"name"`
	Channel   string        `json:"channel"`
	Version   string        `json:"version"`
	OS        string        `json:"os"`
	Arch      string        `json:"arch"`
	Signed    bool          `json:"signed"`
	WebView   bool          `json:"webView"`
	File      string        `json:"file"`
	Size      int64         `json:"size"`
	SHA256    string        `json:"sha256"`
	Expires   int64         `json:"expires"`
	Notes     string        `json:"notes,omitempty"`
	History   []ReleaseNote `json:"history,omitempty"`
	signature []byte
}

type releaseEnvelope struct {
	Release   Release `json:"release"`
	Signature string  `json:"signature"`
}

// The package manifest and Windows installer both use three numeric fields.
func compareVersions(a, b string) (int, error) {
	parse := func(v string) ([3]uint16, error) {
		var numbers [3]uint16
		parts := strings.Split(v, ".")
		if len(parts) != 3 {
			return numbers, errors.New("expected a numeric x.y.z version")
		}
		for i, p := range parts {
			n, err := strconv.ParseUint(p, 10, 16)
			if err != nil || strconv.FormatUint(n, 10) != p {
				return numbers, errors.New("invalid version component")
			}
			numbers[i] = uint16(n)
		}
		return numbers, nil
	}
	left, err := parse(a)
	if err != nil {
		return 0, err
	}
	right, err := parse(b)
	if err != nil {
		return 0, err
	}
	for i, n := range left {
		if n < right[i] {
			return -1, nil
		}
		if n > right[i] {
			return 1, nil
		}
	}
	return 0, nil
}

func generateKeys(privatePath string) (string, error) {
	pub, private, err := ed25519.GenerateKey(rand.Reader)
	if err != nil {
		return "", err
	}
	f, err := os.OpenFile(privatePath, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return "", err
	}
	_, err = io.WriteString(f, base64.StdEncoding.EncodeToString(private)+"\n")
	if closeErr := f.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
		os.Remove(privatePath)
		return "", err
	}
	return base64.StdEncoding.EncodeToString(pub), nil
}

func publicKey(c Config) (ed25519.PublicKey, error) {
	key, err := base64.StdEncoding.Strict().DecodeString(c.PublicKey)
	if err != nil || len(key) != ed25519.PublicKeySize || base64.StdEncoding.EncodeToString(key) != c.PublicKey {
		return nil, errors.New("expected a base64 Ed25519 public key")
	}
	return ed25519.PublicKey(key), nil
}

func feedURL(raw string) (*url.URL, error) {
	u, err := url.Parse(raw)
	if err != nil || u.Hostname() == "" || u.User != nil || u.Opaque != "" || u.RawQuery != "" || u.ForceQuery ||
		strings.Contains(raw, "#") || strings.ContainsAny(u.Path, "\\%") || strings.IndexFunc(u.Path, unicode.IsControl) >= 0 ||
		!strings.HasPrefix(u.Path, "/") || u.Path == "/" || path.Clean(u.Path) != u.Path ||
		strings.Contains(strings.ToLower(u.EscapedPath()), "%2f") {
		return nil, errors.New("expected a direct update feed URL without credentials, query or fragment")
	}
	if u.Scheme != "https" && !(u.Scheme == "http" && (u.Hostname() == "127.0.0.1" || u.Hostname() == "::1")) {
		return nil, errors.New("updates require HTTPS except on the loopback interface")
	}
	if port := u.Port(); port != "" || strings.HasSuffix(u.Host, ":") {
		if n, err := strconv.ParseUint(port, 10, 16); err != nil || n == 0 {
			return nil, errors.New("invalid update server port")
		}
	}
	return u, nil
}

func validateFeed(c Config) error {
	if _, err := publicKey(c); err != nil {
		return err
	}
	_, err := feedURL(c.Feed)
	return err
}

func (r Release) validate(c Config) error {
	if r.Format != releaseFormat || r.ID == "" || r.Name == "" || r.Channel == "" ||
		r.ID != c.ID || r.Name != c.Name || r.Channel != c.Channel || r.OS != runtime.GOOS || r.Arch != runtime.GOARCH ||
		c.Signed && !r.Signed || r.WebView != c.WebView {
		return errors.New("update target differs from installed app")
	}
	if _, err := compareVersions(r.Version, "0.0.0"); err != nil {
		return err
	}
	if r.Expires <= time.Now().Unix() {
		return errors.New("update metadata expired")
	}
	if r.Size <= 0 || r.Size > maxArchiveBytes {
		return errors.New("invalid update archive size")
	}
	if len(r.SHA256) != sha256.Size*2 || strings.ToLower(r.SHA256) != r.SHA256 {
		return errors.New("invalid update digest")
	}
	if _, err := hex.DecodeString(r.SHA256); err != nil {
		return errors.New("invalid update digest")
	}
	if !utf8.ValidString(r.File) || !strings.HasSuffix(r.File, ".zip") || len(r.File) <= 4 ||
		strings.ContainsAny(r.File, "/\\%:?#") || strings.IndexFunc(r.File, unicode.IsControl) >= 0 {
		return errors.New("expected a single ZIP filename")
	}
	return r.validateNotes()
}

func (r Release) verify(c Config) error {
	pub, err := publicKey(c)
	if err != nil {
		return err
	}
	body, err := json.Marshal(r)
	if err != nil {
		return err
	}
	if !ed25519.Verify(pub, body, r.signature) {
		return errors.New("invalid update signature")
	}
	return r.validate(c)
}

func signRelease(c Config, privatePath, archivePath, outputPath string, expires time.Time) error {
	return signReleaseWithChangelog(c, privatePath, archivePath, outputPath, expires, "")
}

func signReleaseWithChangelog(c Config, privatePath, archivePath, outputPath string, expires time.Time, changelogPath string) error {
	if err := validateFeed(c); err != nil {
		return err
	}
	keyInfo, err := os.Lstat(privatePath)
	if err != nil {
		return err
	}
	if !keyInfo.Mode().IsRegular() || keyInfo.Size() > 512 {
		return errors.New("expected a regular private key file")
	}
	raw, err := os.ReadFile(privatePath)
	if err != nil {
		return err
	}
	private, err := base64.StdEncoding.Strict().DecodeString(strings.TrimSpace(string(raw)))
	if err != nil || len(private) != ed25519.PrivateKeySize {
		return errors.New("invalid Ed25519 private key")
	}
	key := ed25519.NewKeyFromSeed(private[:ed25519.SeedSize])
	pub, err := publicKey(c)
	if err != nil {
		return err
	}
	if !key.Equal(ed25519.PrivateKey(private)) || !pub.Equal(key.Public()) {
		return errors.New("update key pair does not match")
	}

	info, err := os.Lstat(archivePath)
	if err != nil {
		return err
	}
	if !info.Mode().IsRegular() || info.Size() <= 0 || info.Size() > maxArchiveBytes || os.SameFile(info, keyInfo) {
		return errors.New("expected a regular ZIP archive up to 1 GiB")
	}
	archive, err := os.Open(archivePath)
	if err != nil {
		return err
	}
	defer archive.Close()
	h := sha256.New()
	size, err := io.Copy(h, io.LimitReader(archive, info.Size()+1))
	if err != nil {
		return err
	}
	if size != info.Size() {
		return errors.New("archive changed while signing")
	}
	r := Release{
		Format: releaseFormat, ID: c.ID, Name: c.Name, Channel: c.Channel, Version: c.Version,
		OS: runtime.GOOS, Arch: runtime.GOARCH, Signed: c.Signed, WebView: c.WebView,
		File: filepath.Base(archivePath), Size: size, SHA256: hex.EncodeToString(h.Sum(nil)), Expires: expires.Unix(),
	}
	if changelogPath != "" {
		if err := r.addChangelog(changelogPath); err != nil {
			return fmt.Errorf("changelog: %w", err)
		}
	}
	if err = r.validate(c); err != nil {
		return err
	}
	body, err := json.Marshal(r)
	if err != nil {
		return err
	}
	data, err := json.Marshal(releaseEnvelope{Release: r, Signature: base64.StdEncoding.EncodeToString(ed25519.Sign(key, body))})
	if err != nil {
		return err
	}
	if len(data) > maxFeedBytes {
		return errors.New("update metadata too large")
	}

	if old, err := os.Lstat(outputPath); err == nil {
		if !old.Mode().IsRegular() || os.SameFile(old, info) || os.SameFile(old, keyInfo) {
			return errors.New("invalid update metadata destination")
		}
		if changelogPath != "" {
			if src, err := os.Lstat(changelogPath); err != nil || os.SameFile(old, src) {
				return errors.New("refusing to overwrite changelog")
			}
		}
	} else if !os.IsNotExist(err) {
		return err
	}
	tmp, err := os.CreateTemp(filepath.Dir(outputPath), ".dracula-feed-*")
	if err != nil {
		return err
	}
	defer os.Remove(tmp.Name())
	_, err = tmp.Write(data)
	if closeErr := tmp.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
		return err
	}
	return os.Rename(tmp.Name(), outputPath)
}

func openUpdate(ctx context.Context, u *url.URL, timeout time.Duration) (*http.Response, error) {
	req, err := http.NewRequestWithContext(ctx, http.MethodGet, u.String(), nil)
	if err != nil {
		return nil, err
	}
	req.Header.Set("Accept-Encoding", "identity")
	req.Header.Set("Cache-Control", "no-cache")
	client := http.Client{Timeout: timeout, CheckRedirect: func(*http.Request, []*http.Request) error { return http.ErrUseLastResponse }}
	response, err := client.Do(req)
	if err != nil {
		return nil, err
	}
	if response.StatusCode != http.StatusOK {
		response.Body.Close()
		return nil, fmt.Errorf("update server returned HTTP %d", response.StatusCode)
	}
	if encoding := response.Header.Get("Content-Encoding"); encoding != "" && !strings.EqualFold(encoding, "identity") {
		response.Body.Close()
		return nil, errors.New("unexpected update encoding")
	}
	return response, nil
}

func fetchRelease(ctx context.Context, c Config) (Release, error) {
	var empty Release
	u, err := feedURL(c.Feed)
	if err != nil {
		return empty, err
	}
	if _, err = publicKey(c); err != nil {
		return empty, err
	}
	resp, err := openUpdate(ctx, u, 20*time.Second)
	if err != nil {
		return empty, err
	}
	defer resp.Body.Close()
	if resp.ContentLength > maxFeedBytes {
		return empty, errors.New("update metadata too large")
	}
	data, err := io.ReadAll(io.LimitReader(resp.Body, maxFeedBytes+1))
	if err != nil {
		return empty, err
	}
	if len(data) > maxFeedBytes {
		return empty, errors.New("update metadata too large")
	}
	var e releaseEnvelope
	if err = json.Unmarshal(data, &e); err != nil {
		return empty, errors.New("invalid update metadata")
	}
	// Require the same representation the signer emitted. In particular do not
	// let unknown fields, duplicate keys or alternate key casing go unsigned.
	canonical, err := json.Marshal(e)
	if err != nil || !bytes.Equal(bytes.TrimSpace(data), canonical) {
		return empty, errors.New("noncanonical update metadata")
	}
	e.Release.signature, err = base64.StdEncoding.Strict().DecodeString(e.Signature)
	if err != nil || base64.StdEncoding.EncodeToString(e.Release.signature) != e.Signature {
		return empty, errors.New("invalid update signature")
	}
	if err = e.Release.verify(c); err != nil {
		return empty, err
	}
	return e.Release, nil
}

// Hold the final progress event until the exact byte count and digest match.
type releaseProgress struct {
	size, total int64
	last        int
	report      func(int)
}

func (p *releaseProgress) Write(chunk []byte) (int, error) {
	p.total += int64(len(chunk))
	percent := int(p.total * 100 / p.size)
	if percent > p.last && percent < 100 {
		p.report(percent)
		p.last = percent
	}
	return len(chunk), nil
}

func downloadRelease(ctx context.Context, c Config, r Release, dest string, progress func(int)) error {
	// Recheck all fields at use time, including expiry after waiting for a user.
	if err := r.verify(c); err != nil {
		return err
	}
	u, err := feedURL(c.Feed)
	if err != nil {
		return err
	}
	u.Path = u.Path[:strings.LastIndex(u.Path, "/")+1] + r.File
	u.RawPath = ""
	resp, err := openUpdate(ctx, u, 5*time.Minute)
	if err != nil {
		return err
	}
	defer resp.Body.Close()
	if resp.ContentLength >= 0 && resp.ContentLength != r.Size {
		return errors.New("update length does not match manifest")
	}
	f, err := os.OpenFile(dest, os.O_CREATE|os.O_EXCL|os.O_WRONLY, 0600)
	if err != nil {
		return err
	}
	complete := false
	defer func() {
		if !complete {
			f.Close()
			os.Remove(dest)
		}
	}()
	h := sha256.New()
	dst := io.MultiWriter(f, h)
	if progress != nil {
		progress(0)
		dst = io.MultiWriter(dst, &releaseProgress{size: r.Size, report: progress})
	}
	n, err := io.Copy(dst, io.LimitReader(resp.Body, r.Size+1))
	if err != nil {
		return err
	}
	if n != r.Size || hex.EncodeToString(h.Sum(nil)) != r.SHA256 {
		return errors.New("update archive does not match manifest")
	}
	if err = f.Close(); err != nil {
		return err
	}
	if err = ctx.Err(); err != nil {
		return err
	}
	if err = r.validate(c); err != nil {
		return err
	}
	complete = true
	if progress != nil {
		progress(100)
	}
	return nil
}
