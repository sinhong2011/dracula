"""Exercise this trusted app's own AppKit tray, without global input or screenshots."""

import os
from pathlib import Path
import select
import subprocess
import time

from desktop import TRAY_STEPS
from desktop_macos import _replace, _source, _workspace


def prepare(project: Path, folder: Path, screen: dict) -> Path:
    """Statically link the observer in an isolated copy of the real app."""
    root, app = _workspace(project, folder, screen["entry"])
    source = (root / app / "main.blood").read_text(encoding="utf-8-sig")
    if "dracula.tray.open(" not in source or "dracula.next(" not in source:
        raise ValueError("Tray review needs a single-window dracula.next app with dracula.tray.open")
    # Do not even open a window marked private by the app.
    runner = root / "pkg/dracula/app.blood"
    before = "    let keep = runner.next(mut app,"
    code = _replace(runner.read_text(encoding="utf-8-sig"), before,
                    "    if options.screen_share_private { return false }\n" + before)
    runner.write_text(code, encoding="utf-8")

    tray = root / "pkg/dracula_tray"
    manifest = tray / "package.blood"
    helper = Path(__file__).with_suffix(".m")
    _source(helper)
    code = _replace(manifest.read_text(encoding="utf-8-sig"), 'c_sources: ["tray_mac.m"]',
                    'c_sources: ["tray_mac.m", "tray_macos.m"]')
    with (tray / helper.name).open("xb") as out:
        out.write(helper.read_bytes())
    manifest.write_text(code, encoding="utf-8")
    return root


_EVENTS = {"visible": b"V", "hidden": b"H", "exited": b"Q"}
_FAILURES = {
    b"A": ("error", "Expected a single normal window"),
    b"P": ("error", "Private windows cannot be reviewed"),
    b"W": ("missing", "The original window was destroyed"),
    b"C": ("missing", "Window has no enabled close button"),
    b"B": ("missing", "No active Dracula status button"),
    b"M": ("missing", "Tray menu action is missing or disabled"),
}


def _observe(process, pipe) -> list[dict]:
    results = []
    for action, expected in TRAY_STEPS:
        start = time.monotonic()
        timeout = 6 if action == "open" else 3 if action == "menu-quit" else 2
        detail = ""
        if not select.select([pipe], [], [], timeout)[0]:
            observed, detail = "timeout", f"No response to {action} within {timeout}s"
        else:
            event = pipe.read(1)
            if not event:
                observed = "error" if action in ("open", "menu-quit") else "exited"
                detail = ("App stopped before opening a normal, shareable window" if action == "open"
                          else f"App stopped before {action} completed")
            elif event != _EVENTS[expected]:
                observed, detail = _FAILURES.get(event, ("error", "Unexpected tray event"))
            elif event == b"Q":
                # The menu callback only requests Quit. Success requires normal
                # termination after the app consumes it in its own event loop.
                try:
                    status = process.wait(timeout=max(0, timeout - (time.monotonic() - start)))
                    observed = "exited"
                    if status:
                        observed, detail = "error", f"App exited with code {status}"
                except subprocess.TimeoutExpired:
                    observed, detail = "timeout", "App did not exit after the Quit request"
            else:
                observed = "visible" if event == b"V" else "hidden"
        row = {"action": action, "observed": observed, "ms": round((time.monotonic() - start) * 1000)}
        results.append(row)
        if detail:
            row["detail"] = detail
            break
    return results


def interact(exe: Path, work: Path, screen: dict) -> list[dict]:
    # An anonymous pipe separates observations from any application log output.
    reader, writer = os.pipe()
    with os.fdopen(reader, "rb", buffering=0) as pipe, os.fdopen(writer, "wb") as output:
        with subprocess.Popen([exe], cwd=work, stdin=subprocess.DEVNULL,
                              stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL,
                              env={**os.environ, "DRACULA_TRAY_REVIEW_FD": str(writer)},
                              pass_fds=(writer,)) as process:
            output.close()
            try:
                return _observe(process, pipe)
            finally:
                if process.poll() is None:
                    process.kill()
