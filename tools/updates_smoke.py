"""Exercise the packaged UI with real signed, local-only update data."""
from __future__ import annotations

import functools
import hashlib
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
import json
import os
from pathlib import Path
import shutil
import subprocess
import sys
import tempfile
import threading
import time
from zipfile import ZipFile

ROOT = Path(__file__).resolve().parents[1]
WINDOWS = sys.platform == "win32"
PLATFORM = "windows-x64" if WINDOWS else "macos-arm64"
APP = "Monitor Updates"


class LocalFeed(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def digest(path):
    return hashlib.sha256(path.read_bytes()).hexdigest()


def exercise(work, url):
    env = os.environ.copy()
    for key in ("DRACULA_UPDATE_HEALTH", "DRACULA_BUNDLE_ID", "DRACULA_UPDATE_KEY_FILE"):
        env.pop(key, None)
    project = work / APP
    dist = project / "dist"
    feed = work / "public"
    appdir = work / "portable"
    key = work / "private.key"
    settings = project / "dracula.updates.json"
    meta = f"latest-{PLATFORM}.json"
    cli = Path(sys.argv[1]).resolve(strict=True) if len(sys.argv) > 1 else ROOT / ("dracula.exe" if os.name == "nt" else "dracula")

    def command(script, *args, capture=False):
        result = subprocess.run([script, *args],
                                env=env, check=True, cwd=work, timeout=360, text=True,
                                stdout=subprocess.PIPE if capture else None)
        return result.stdout.strip() if capture else None

    command(cli, "new", project, "--template", "updates", "--offline")
    pub = command(cli, "updates", "keygen", key, capture=True)
    if len(pub) != 44:
        raise RuntimeError("Expected only the public key on stdout")
    env["DRACULA_UPDATE_KEY_FILE"] = str(key)
    config = dict(id="org.example.dracula.monitor", channel="local",
                  feed=url + "/latest-{platform}.json", publicKey=pub)
    log = project / "News" / "Release notes.md"
    log.parent.mkdir()
    # Force a real multi-read pipe transfer with UTF-8 and escaped newlines.
    entries = {
        "0.4.0": "Restored startup.",
        "0.3.0": "New startup.",
        "0.2.0": "多語言更新\n" + ("查詢 & 搜尋\n" * 360) + "完成",
        "0.1.6": "Later\nLine two",
        "0.1.5": "Skip this version",
        "0.1.0": "First release",
    }
    log.write_text("## Unreleased\nPrivate draft\n\n" + "\n\n".join(
        f"## [{v}] - 2026-12-25\n\n{text}" for v, text in entries.items()), encoding="utf-8")
    main = project / "app/main.blood"
    manifest = project / "app/package.blood"
    source = main.read_text(encoding="utf-8")
    version = manifest.read_text(encoding="utf-8")
    if "run(false)" not in source or 'version: "0.1.0"' not in version:
        raise RuntimeError("Update template changed")

    # Drive the disposable UI through the same request and save handlers as
    # the buttons. Production code never auto-accepts a release.
    decision = "if verify { app.state.request = .Install }"
    saved = ".Saved => {"
    deferred = ".Deferred(version, _) => { if verify { return .Some(8) }"
    if source.count(decision) != 1 or source.count(saved) != 1 or source.count(deferred) != 1:
        raise RuntimeError("Update decision handler changed")
    source = source.replace(decision, """if verify {
                if app.state.version == "0.2.0" {
                    if !app.state.notes.starts_with("多語言更新") || !app.state.notes.ends_with("完成") ||
                        app.state.history.len() != 2 || app.state.history[0].version != "0.1.6" ||
                        app.state.history[1].notes != "Skip this version" { return .Some(10) }
                }
                app.state.request = match app.state.version {
                    "0.1.5" => .Skip
                    "0.1.6" => .Later
                    _ => .Install
                }
            }""").replace(saved, saved + " if verify { return .Some(9) }")

    # Let one short, already persisted reminder expire while this window stays open.
    source = source.replace(deferred, ".Deferred(version, remaining) => { if verify && remaining > 3 { return .Some(8) }")

    def package(ver, broken=False):
        settings.write_text(json.dumps(config), encoding="utf-8")
        main.write_text(source.replace("run(false)", "42u8" if broken else "run(true)"), encoding="utf-8")
        manifest.write_text(version.replace('version: "0.1.0"', f'version: "{ver}"'), encoding="utf-8")
        opts = ["--updates"]
        if ver == "0.1.0":
            opts.append("--installer")
        command(cli, "package", "--project", project, *opts)
        bundle = dist / f"{APP}-{ver}-{PLATFORM}.zip"
        for artifact in (bundle, dist / meta):
            sidecar = Path(str(artifact) + ".sha256")
            if sidecar.read_text().strip() != f"{digest(artifact)}  {artifact.name}":
                raise RuntimeError("Bad package checksum")
        with ZipFile(bundle) as archive:
            if b"MIT License" not in archive.read("Dracula-LICENSE.txt"):
                raise RuntimeError("Missing framework license")
            if any(n.endswith((".key", ".go", ".ps1", "dracula.updates.json")) for n in archive.namelist()):
                raise RuntimeError("Unexpected build file in package")
        metadata = json.loads((dist / meta).read_bytes())["release"]
        if ver == "0.1.0":
            if "notes" in metadata or "history" in metadata:
                raise RuntimeError("Opt-out changed the legacy document")
        elif metadata["notes"] != entries[ver] or b"Private draft" in (dist / meta).read_bytes():
            raise RuntimeError("Wrong or unpublished release notes")
        shutil.copyfile(bundle, feed / bundle.name)
        shutil.copyfile(dist / meta, feed / meta)
        return bundle

    initial = package("0.1.0")
    if WINDOWS:
        with ZipFile(initial) as archive:
            archive.extractall(appdir)
        exe = appdir / (APP + ".exe")
        helper = appdir / "DraculaUpdater.exe"
    else:
        subprocess.run(["/usr/bin/ditto", "-x", "-k", initial, appdir], check=True)
        bundle_dir = appdir / (APP + ".app")
        exe = bundle_dir / "Contents/MacOS" / APP
        helper = bundle_dir / "Contents/Helpers/DraculaUpdater"
    userfile = appdir / "user.txt"
    userfile.write_text("preserve", encoding="utf-8")
    runtime = env.copy()
    runtime.pop("DRACULA_UPDATE_KEY_FILE", None)
    state = work / "state"
    state.mkdir()
    runtime["APPDATA" if WINDOWS else "HOME"] = str(state)

    def probe(*args, expect=None, reject=False):
        result = subprocess.run([helper, *args], env=runtime, cwd=appdir, capture_output=True, timeout=35, text=True)
        if reject and result.returncode and result.stdout.rstrip().endswith("error update"):
            return
        if reject or result.returncode or result.stdout.strip() != expect:
            raise RuntimeError(f"Unexpected helper response {result.returncode}: {result.stdout!r} {result.stderr!r}")

    def offer(cmd, target, history):
        result = subprocess.run([helper, cmd], env=runtime, cwd=appdir, capture_output=True, timeout=35)
        if result.returncode:
            raise RuntimeError(f"Updater {cmd} for {target} exited {result.returncode}: "
                               f"{result.stdout[:128]!r} {result.stderr[:1024]!r}")
        frames = result.stdout.splitlines()
        if len(frames) != 1 or not frames[0].startswith(b"offer "):
            raise RuntimeError(f"Unexpected offer frame for {cmd}")
        value = json.loads(frames[0][6:])
        if value != dict(version=target, notes=entries[target],
                         history=[dict(version=v, notes=entries[v]) for v in history]):
            raise RuntimeError("Offer mismatch or installed history leaked into the UI")

    def window(expected):
        child = subprocess.run([exe], cwd=appdir, env=runtime, timeout=55)
        if child.returncode != expected:
            raise RuntimeError(f"Expected window exit {expected}, got {child.returncode}")

    def settled():
        # The install process outlives the original UI. It keeps its per-run directory until
        # the launched app acknowledges its first frame, or the restored app has restarted.
        for _ in range(350):
            if not list(appdir.glob(".dracula-update-*")) and helper.is_file() and exe.is_file():
                break
            time.sleep(0.1)
        else:
            raise RuntimeError(f"Pending update files: {list(appdir.glob('.dracula-update-*/**/*'))}")
        if userfile.read_text() != "preserve":
            raise RuntimeError("Unrelated file changed")
        if not WINDOWS:
            subprocess.run(["/usr/bin/codesign", "--verify", "--strict", bundle_dir], check=True)

    probe("check", expect="current")
    window(3)
    old = digest(helper)
    config["changelog"] = "News/Release notes.md"
    package("0.1.5")
    offer("auto", "0.1.5", [])
    window(9)
    probe("auto", expect="skipped 0.1.5")
    window(7)
    offer("inspect", "0.1.5", [])
    package("0.1.6")
    offer("auto", "0.1.6", ["0.1.5"])
    window(9)
    result = subprocess.run([helper, "auto"], env=runtime, cwd=appdir, timeout=35, check=True,
                            capture_output=True, text=True)
    status, version_seen, seconds = result.stdout.split()
    if (status, version_seen) != ("deferred", "0.1.6") or not 86300 <= int(seconds) <= 86400:
        raise RuntimeError("Did not restore the remaining 24-hour reminder interval")
    window(8)
    offer("inspect", "0.1.6", ["0.1.5"])
    probe("reset", expect="saved")
    offer("auto", "0.1.6", ["0.1.5"])
    probe("remind", "0.1.6", "3", expect="saved")
    started = time.monotonic()
    window(9)
    if time.monotonic() - started < 2.5:
        raise RuntimeError("Window ignored the pending reminder")
    window(8)
    print("Skip, reminder, manual override, reset and live expiry passed across real processes.", flush=True)
    good = package("0.2.0")
    offer("auto", "0.2.0", ["0.1.6", "0.1.5"])
    probe("check", expect="available 0.2.0")
    probe("install", "0.1.1", str(os.getpid()), reject=True)
    data = (feed / meta).read_bytes()
    (feed / meta).write_bytes(data.replace(b"Skip this version", b"Changed history"))
    probe("inspect", reject=True)
    (feed / meta).write_bytes(data.replace("多語言更新".encode(), b"Changed release"))
    probe("auto", reject=True)
    (feed / meta).write_bytes(data.replace(b"0.2.0", b"9.9.9"))
    probe("check", reject=True)
    (feed / meta).write_bytes(data)
    damaged = feed / good.name
    with damaged.open("r+b") as out:
        out.write(b"xx")
    window(5)
    settled()
    if digest(helper) != old:
        raise RuntimeError("A modified download was installed")
    shutil.copyfile(good, damaged)
    print("Rejected a changed target, tampered manifest and modified archive.", flush=True)
    window(0)
    settled()
    probe("check", expect="current")
    new = digest(helper)
    if new == old:
        raise RuntimeError("New helper missing")
    print("Installed 0.2.0 after the real window exited and the new window acknowledged startup.", flush=True)
    working = digest(exe)
    package("0.3.0", broken=True)
    window(0)
    settled()
    probe("check", expect="blocked 0.3.0")
    probe("reset", expect="saved")
    probe("inspect", expect="blocked 0.3.0")
    window(4)
    if digest(helper) != new or digest(exe) != working:
        raise RuntimeError("Previous application was not restored")
    print("Restored 0.2.0 after failed startup, blocked 0.3.0 and preserved user data.", flush=True)
    package("0.4.0")
    probe("check", expect="available 0.4.0")
    offer("inspect", "0.4.0", ["0.3.0"])
    window(0)
    settled()
    probe("check", expect="current")
    if digest(helper) == new:
        raise RuntimeError("A later working update was skipped")
    print("A later healthy 0.4.0 release installed after rollback.", flush=True)


def main():
    if sys.platform not in {"win32", "darwin"}:
        raise SystemExit("Run on a Windows or macOS desktop")
    with tempfile.TemporaryDirectory(prefix="dracula-updates-") as base:
        work = Path(base).resolve()
        public = work / "public"
        public.mkdir()
        handler = functools.partial(LocalFeed, directory=str(public))
        with ThreadingHTTPServer(("127.0.0.1", 0), handler) as server:
            thread = threading.Thread(target=server.serve_forever, daemon=True)
            thread.start()
            try:
                exercise(work, f"http://127.0.0.1:{server.server_port}")
            finally:
                server.shutdown()
                thread.join()


if __name__ == "__main__":
    main()
