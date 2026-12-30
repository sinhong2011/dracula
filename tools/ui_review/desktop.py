"""Review an explicitly configured Blood app in the active desktop session."""

from hashlib import sha256
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

import native


# The platform adapters observe the real app. Only the parent decides pass/fail.
TRAY_STEPS = (
    ("open", "visible"), ("close", "hidden"), ("icon", "visible"),
    ("close-again", "hidden"), ("menu-show", "visible"), ("menu-quit", "exited"),
)


def assess_tray(observations):
    """Stop at the first mismatch. Missing evidence must never count as a pass."""
    if not isinstance(observations, list) or len(observations) > len(TRAY_STEPS):
        raise ValueError("Invalid tray lifecycle observations")
    steps = []
    failed = False
    for index, (action, expected) in enumerate(TRAY_STEPS):
        step = {"action": action, "expected": expected, "status": "skipped"}
        steps.append(step)
        if failed:
            continue
        if index >= len(observations):
            step.update(status="failed", observed="missing", detail="No observation received for this action.")
            failed = True
            continue
        sample = observations[index]
        if (not isinstance(sample, dict) or sample.get("action") != action
                or sample.get("observed") not in ("visible", "hidden", "exited", "missing", "timeout", "error")
                or type(sample.get("ms")) is not int or sample["ms"] < 0
                or not isinstance(sample.get("detail", ""), str)):
            step.update(status="failed", observed="error", detail="Invalid or out-of-order observation.")
            failed = True
            continue
        failed = sample["observed"] != expected
        step.update(status="failed" if failed else "passed", observed=sample["observed"], ms=sample["ms"])
        if sample.get("detail"):
            step["detail"] = sample["detail"][:500]
    return steps


def configuration(project: Path) -> dict:
    screens = {}
    shared = ["pkg/dracula/**", "workspace.blood", "package.lock"]

    def add_tray(entry, files):
        inputs = [*files, "pkg/dracula_tray/**"]
        screens["tray-window"] = {"entry": entry, "surface": "window", "files": inputs}
        screens["tray-menu"] = {"entry": entry, "surface": "tray-menu", "files": inputs}

    if (project / "examples/starter/main.blood").is_file():
        screens["starter"] = {"entry": "starter.main", "surface": "window", "files": ["examples/starter/**"]}
        if (project / "examples/traydemo/main.blood").is_file():
            add_tray("traydemo.main", ["examples/traydemo/**"])
    else:
        folder = project / "app" if (project / "app/package.blood").is_file() else project
        package = folder / "package.blood"
        entry = "app.main"
        if package.is_file():
            match = re.search(r'\bentry\s*:\s*"([^"]+)"', package.read_text(encoding="utf-8-sig"))
            if match:
                entry = match[1]
        native.validate_entry(entry)
        files = ["app/**"] if folder != project else ["*.blood"]
        source = folder / "main.blood"
        if source.is_file() and "dracula.tray.open(" in source.read_text(encoding="utf-8-sig"):
            add_tray(entry, files)
        else:
            screens["window"] = {"entry": entry, "surface": "window", "files": files}

    return {"target": {"kind": "desktop"}, "blast_radius": shared, "screens": screens}


def validate(screen: dict) -> None:
    native.validate_entry(screen.get("entry"))
    if screen.keys() - {"entry", "surface", "files"}:
        raise ValueError("Desktop screens only accept entry, surface and files")
    if screen.get("surface") not in ("window", "tray-menu"):
        raise ValueError("Expected desktop surface window or tray-menu")


def _windows(exe, work, screen, dest=None):
    import desktop_windows as windows

    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = 4  # SW_SHOWNOACTIVATE
    with subprocess.Popen([exe], cwd=work, env={**os.environ, "DRACULA_UI_REVIEW": "1"},
                          startupinfo=startup, creationflags=subprocess.CREATE_NO_WINDOW,
                          stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as child:
        try:
            if dest is None:
                import tray_windows
                return tray_windows.interact(child, screen)
            return windows.capture(child, screen, dest)
        finally:
            if child.poll() is None:
                try:
                    windows.close(child)
                    child.wait(timeout=2)
                except subprocess.TimeoutExpired:
                    pass
                finally:
                    if child.poll() is None:
                        child.kill()
                        child.wait(timeout=5)


class Desktop:
    """Reuse a build within a run, with a new child and working directory per screen."""

    def __init__(self, project: Path, config: dict):
        if config.get("target") != {"kind": "desktop"}:
            raise ValueError("Desktop capture requires a desktop target without external paths")
        self.prepare = None
        if sys.platform == "win32":
            self.launch = _windows
        elif sys.platform == "darwin":
            from desktop_macos import capture, prepare
            self.launch = capture
            self.prepare = prepare
        else:
            raise RuntimeError("Desktop capture requires Windows or macOS")
        self.project = project
        self.builds = {}

    def __enter__(self):
        self.temp = tempfile.TemporaryDirectory(prefix="dracula-desktop-")
        self.folder = Path(self.temp.name).resolve()
        return self

    def __exit__(self, *args):
        self.temp.cleanup()

    def _build(self, screen, prepare, purpose):
        validate(screen)
        entry = screen["entry"]
        key = (entry, purpose if prepare else None)
        if key not in self.builds:
            folder = Path(tempfile.mkdtemp(dir=self.folder))
            exe = folder / ("review.exe" if os.name == "nt" else "review")
            source = prepare(self.project, folder, screen) if prepare else self.project
            native.build(source, entry, exe)
            self.builds[key] = exe
        return self.builds[key], Path(tempfile.mkdtemp(dir=self.folder))

    def interact(self, screen: dict) -> list:
        if screen.get("surface") != "tray-menu":
            raise ValueError("Interaction checks require a tray-menu screen")
        if sys.platform == "darwin":
            from tray_macos import interact, prepare
        else:
            interact, prepare = _windows, None
        exe, work = self._build(screen, prepare, "interact")
        return assess_tray(interact(exe, work, screen))

    def capture(self, name: str, screen: dict, dest: Path) -> dict:
        exe, work = self._build(screen, self.prepare, screen["surface"])
        frame = work / "surface.png"
        metadata = self.launch(exe, work, screen, frame)
        data, width, height = native._png(frame)
        if (metadata["width"], metadata["height"]) != (width, height):
            raise ValueError("Desktop capture dimensions changed during collection")
        with dest.open("xb") as output:
            output.write(data)
        record = {"entry": screen["entry"], "surface": screen["surface"], "width": width, "height": height,
                  "content_only": sys.platform == "darwin" or bool(metadata.get("has_frame"))}
        if metadata.get("has_frame"):
            full, _, _ = native._png(work / "window.png")
            framed = dest.with_name("frame." + dest.name)
            with framed.open("xb") as output:
                output.write(full)
            record.update(window_frame=framed.name, frame_sha256=sha256(full).hexdigest())
        return record
