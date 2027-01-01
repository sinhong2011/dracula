package main

import (
	"bytes"
	"encoding/json"
	"errors"
	"io"
	"os"
	"path/filepath"
	"strings"
	"time"
)

const (
	maxReminderSeconds = 30 * 24 * 60 * 60
	maxPreferenceBytes = 256
)

// Only automatic offers consult this record. A zero delay skips one exact
// version. A positive delay expires even if the app was closed in between.
type updatePreference struct {
	Version string    `json:"version"`
	Saved   time.Time `json:"saved"`
	Seconds int64     `json:"seconds"`
}

func (p updatePreference) validate() error {
	if p.Seconds < 0 || p.Seconds > maxReminderSeconds || p.Saved.IsZero() {
		return errors.New("invalid update reminder")
	}
	_, err := compareVersions(p.Version, "0.0.0")
	return err
}

// Reuse statePath's installation, app and channel identity. Never change
// the independent rollback record when saving or clearing a user choice.
func preferencePath(state string) string {
	return strings.TrimSuffix(state, ".failed") + ".preferences.json"
}

func preferenceFile(path string) (os.FileInfo, error) {
	info, err := os.Lstat(path)
	if errors.Is(err, os.ErrNotExist) {
		return nil, nil
	}
	if err == nil && !info.Mode().IsRegular() {
		return nil, errors.New("expected a regular update preferences file")
	}
	return info, err
}

func savePreference(state, version string, seconds int64, now time.Time) error {
	p := updatePreference{Version: version, Saved: now.UTC(), Seconds: seconds}
	if err := p.validate(); err != nil {
		return err
	}
	data, err := json.Marshal(p)
	if err != nil {
		return err
	}
	path := preferencePath(state)
	dir := filepath.Dir(path)
	if err := os.MkdirAll(dir, 0700); err != nil {
		return err
	}
	if _, err := preferenceFile(path); err != nil {
		return err
	}
	temp, err := os.CreateTemp(dir, ".preferences-*")
	if err != nil {
		return err
	}
	defer os.Remove(temp.Name())
	if _, err = temp.Write(data); err == nil {
		err = temp.Sync()
	}
	if closeErr := temp.Close(); err == nil {
		err = closeErr
	}
	if err != nil {
		return err
	}
	return os.Rename(temp.Name(), path)
}

func clearPreference(state string) error {
	path := preferencePath(state)
	if info, err := preferenceFile(path); err != nil || info == nil {
		return err
	}
	err := os.Remove(path)
	if errors.Is(err, os.ErrNotExist) {
		return nil
	}
	return err
}

func preferenceStatus(state, version string, now time.Time) (status string, remainingSeconds int64, err error) {
	path := preferencePath(state)
	info, err := preferenceFile(path)
	if err != nil || info == nil {
		return "", 0, err
	}
	file, err := os.Open(path)
	if err != nil {
		return "", 0, err
	}
	defer file.Close()
	data, err := io.ReadAll(io.LimitReader(file, maxPreferenceBytes+1))
	if err != nil {
		return "", 0, err
	}
	// Read only the helper's exact encoding. Missing, null or duplicated
	// seconds must never turn a reminder into a permanent skip.
	var p updatePreference
	if len(data) > maxPreferenceBytes || json.Unmarshal(data, &p) != nil || p.validate() != nil {
		return "", 0, errors.New("invalid update preferences")
	}
	if encoded, err := json.Marshal(p); err != nil || !bytes.Equal(encoded, data) {
		return "", 0, errors.New("unexpected update preferences format")
	}
	if p.Version != version {
		return "", 0, nil
	}
	if p.Seconds == 0 {
		return "skipped", 0, nil
	}
	until := p.Saved.Add(time.Duration(p.Seconds) * time.Second)
	if !now.Before(p.Saved) && now.Before(until) {
		// Round up. Waking just before the deadline must not start a poll loop.
		return "deferred", int64((until.Sub(now) + time.Second - 1) / time.Second), nil
	}
	return "", 0, nil
}
