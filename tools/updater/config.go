package main

// Config is linked into each updater at package time. A downloaded release cannot
// choose the key or the feed that authenticates it.
type Config struct {
	ID, Name, Version, Channel, Feed, PublicKey string
	WebView, Signed                             bool
}
