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
    cli = Path(sys.argv[1]).resolve(strict=True) if len(sys.argv) > 1 else ROOT / "dracula.ps1"

    def command(script, *args, capture=False):
        cmd = ["pwsh", "-NoLogo", "-NoProfile", "-File", script] if script.suffix == ".ps1" else [script]
        result = subprocess.run([*cmd, *args],
                                env=env, check=True, cwd=work, timeout=360, text=True,
                                stdout=subprocess.PIPE if capture else None)
        return result.stdout.strip() if capture else None

    command(cli, "new", project, "--template", "updates", "--offline")
    pub = command(cli, "updates", "keygen", key, capture=True)
    if len(pub) != 44:
        raise RuntimeError("Expected only the public key on stdout")
    env["DRACULA_UPDATE_KEY_FILE"] = str(key)
    settings.write_text(json.dumps(dict(id="org.example.dracula.monitor", channel="local",
                                         feed=url + "/latest-{platform}.json", publicKey=pub)), encoding="utf-8")
    main = project / "app/main.blood"
    manifest = project / "app/package.blood"
    source = main.read_text(encoding="utf-8")
    version = manifest.read_text(encoding="utf-8")
    if "run(false)" not in source or 'version: "0.1.0"' not in version:
        raise RuntimeError("Update template changed")

    def package(ver, broken=False):
        # Only the disposable app auto-confirms an install. Real projects require a click.
        main.write_text(source.replace("run(false)", "42u8" if broken else "run(true)"), encoding="utf-8")
        manifest.write_text(version.replace('version: "0.1.0"', f'version: "{ver}"'), encoding="utf-8")
        opts = ["--updates"]
        if ver == "0.1.0":
            opts.append("--installer")
        command(project / "dracula.ps1", "package", *opts)
        bundle = dist / f"{APP}-{ver}-{PLATFORM}.zip"
        for artifact in (bundle, dist / meta):
            sidecar = Path(str(artifact) + ".sha256")
            if sidecar.read_text().strip() != f"{digest(artifact)}  {artifact.name}":
                raise RuntimeError("Bad package checksum")
        with ZipFile(bundle) as archive:
            if b"Go Authors" not in archive.read("Dracula-LICENSE.txt"):
                raise RuntimeError("Missing Go notice")
            if any(n.endswith((".key", ".go", ".ps1", "dracula.updates.json")) for n in archive.namelist()):
                raise RuntimeError("Unexpected build file in package")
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
    good = package("0.2.0")
    probe("check", expect="available 0.2.0")
    probe("install", "0.1.1", str(os.getpid()), reject=True)
    data = (feed / meta).read_bytes()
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
    window(4)
    if digest(helper) != new or digest(exe) != working:
        raise RuntimeError("Previous application was not restored")
    print("Restored 0.2.0 after failed startup, blocked 0.3.0 and preserved user data.", flush=True)
    package("0.4.0")
    probe("check", expect="available 0.4.0")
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
