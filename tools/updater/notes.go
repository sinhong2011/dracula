package main

import (
	"crypto/ed25519"
	"encoding/base64"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"os"
	"slices"
	"strings"
	"time"
	"unicode"
	"unicode/utf8"
)

const (
	maxChangelogBytes = 1 << 20
	maxNoteBytes      = 8192
	maxHistory        = 20
)

type ReleaseNote struct {
	Version string `json:"version"`
	Notes   string `json:"notes"`
}

func unsafeNoteRune(ch rune) bool {
	return (unicode.IsControl(ch) && ch != '\n' && ch != '\t') || unicode.Is(unicode.Bidi_Control, ch)
}

func validNote(text string) bool {
	return len(text) <= maxNoteBytes && strings.TrimSpace(text) != "" &&
		utf8.ValidString(text) && strings.IndexFunc(text, unsafeNoteRune) < 0
}

// Check the publisher's data at both ends. History is a strictly descending
// list, never including the offered version or releases newer than it.
func (r Release) validateNotes() error {
	if r.Notes == "" && len(r.History) == 0 {
		return nil
	}
	if !validNote(r.Notes) || len(r.History) > maxHistory {
		return errors.New("invalid release notes or history length")
	}
	previous := r.Version
	for _, note := range r.History {
		cmp, err := compareVersions(previous, note.Version)
		if err != nil || cmp <= 0 || !validNote(note.Notes) {
			return errors.New("invalid release history")
		}
		previous = note.Version
	}
	return nil
}

func (r *Release) addChangelog(path string) error {
	info, err := os.Lstat(path)
	if err != nil {
		return err
	}
	if !info.Mode().IsRegular() || info.Size() > maxChangelogBytes {
		return errors.New("expected a regular file of at most 1 MiB")
	}
	file, err := os.Open(path)
	if err != nil {
		return err
	}
	defer file.Close()
	if opened, err := file.Stat(); err != nil || !os.SameFile(info, opened) {
		return errors.New("file changed before reading")
	}
	data, err := io.ReadAll(io.LimitReader(file, maxChangelogBytes+1))
	if err != nil {
		return err
	}
	if int64(len(data)) != info.Size() {
		return errors.New("file size changed while reading")
	}
	notes, history, err := parseChangelog(string(data), r.Version)
	if err != nil {
		return err
	}
	r.Notes = notes
	// Size the actual escaped JSON. Base64 always has the same length for
	// an Ed25519 signature. Include only whole sections, newest first.
	placeholder := strings.Repeat("A", base64.StdEncoding.EncodedLen(ed25519.SignatureSize))
	for _, note := range history {
		r.History = append(r.History, note)
		b, err := json.Marshal(releaseEnvelope{Release: *r, Signature: placeholder})
		if err != nil {
			return err
		}
		if len(b) > maxFeedBytes {
			r.History = r.History[:len(r.History)-1]
			break
		}
	}
	return nil
}

// Accept a numeric heading or a Keep a Changelog heading with an optional
// ISO date. Other level-two headings (e.g. Unreleased) end the previous entry.
func headingVersion(title string) (string, error) {
	fields := strings.Fields(title)
	if len(fields) == 0 {
		return "", nil
	}
	version := fields[0]
	if strings.HasPrefix(version, "[") && strings.HasSuffix(version, "]") {
		version = version[1 : len(version)-1]
	}
	number := strings.TrimLeft(version, "[vV")
	if number == "" || number[0] < '0' || number[0] > '9' {
		return "", nil
	}
	if _, err := compareVersions(version, "0.0.0"); err != nil {
		return "", err
	}
	if len(fields) != 1 {
		if len(fields) != 3 || fields[1] != "-" {
			return "", errors.New("expected a version followed by an optional - YYYY-MM-DD")
		}
		if _, err := time.Parse(time.DateOnly, fields[2]); err != nil {
			return "", err
		}
	}
	return version, nil
}

func parseChangelog(text, version string) (string, []ReleaseNote, error) {
	text = strings.ReplaceAll(strings.TrimPrefix(text, "\ufeff"), "\r\n", "\n")
	if !utf8.ValidString(text) || strings.IndexFunc(text, unsafeNoteRune) >= 0 {
		return "", nil, errors.New("expected UTF-8 text without unsafe controls")
	}
	entries := make(map[string]string)
	var current, fence string
	var start, end int
	for line := range strings.SplitAfterSeq(text, "\n") {
		offset := end
		end += len(line)
		// Inside fenced examples a line like ## 0.0.1 is literal text.
		content := strings.TrimLeft(line, " ")
		if len(line)-len(content) > 3 {
			continue
		}
		if fence != "" {
			if strings.HasPrefix(content, fence) && strings.Trim(strings.TrimSpace(content), fence[:1]) == "" {
				fence = ""
			}
			continue
		}
		if strings.HasPrefix(content, "~~~") || strings.HasPrefix(content, "```") {
			fence = content[:len(content)-len(strings.TrimLeft(content, content[:1]))]
			continue
		}
		if !strings.HasPrefix(content, "## ") && !strings.HasPrefix(content, "##\t") && strings.TrimSpace(content) != "##" {
			continue
		}
		if current != "" {
			entries[current] = strings.TrimSpace(text[start:offset])
		}
		next, err := headingVersion(content[2:])
		if err != nil {
			return "", nil, fmt.Errorf("invalid level-two release heading: %w", err)
		}
		if _, duplicate := entries[next]; duplicate {
			return "", nil, fmt.Errorf("duplicate version %s", next)
		}
		current, start = next, end
	}
	if fence != "" {
		return "", nil, errors.New("unterminated code fence")
	}
	if current != "" {
		entries[current] = strings.TrimSpace(text[start:])
	}
	notes, found := entries[version]
	if !found {
		return "", nil, fmt.Errorf("missing section for %s", version)
	}
	history := []ReleaseNote{}
	for id, body := range entries {
		order, err := compareVersions(id, version)
		if err != nil {
			return "", nil, err
		}
		if order > 0 {
			continue
		}
		if !validNote(body) {
			return "", nil, fmt.Errorf("section %s requires 1 to %d UTF-8 bytes", id, maxNoteBytes)
		}
		if order < 0 {
			history = append(history, ReleaseNote{Version: id, Notes: body})
		}
	}
	slices.SortFunc(history, func(a, b ReleaseNote) int {
		cmp, _ := compareVersions(b.Version, a.Version)
		return cmp
	})
	return notes, history[:min(len(history), maxHistory)], nil
}
