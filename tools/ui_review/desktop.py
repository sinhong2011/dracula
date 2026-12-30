"""Review an explicitly configured Blood app in the active desktop session."""

from hashlib import sha256
import os
from pathlib import Path
import re
import subprocess
import sys
import tempfile

import native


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


def _windows(exe, work, screen, dest):
    import desktop_windows as windows

    startup = subprocess.STARTUPINFO()
    startup.dwFlags |= subprocess.STARTF_USESHOWWINDOW
    startup.wShowWindow = 4  # SW_SHOWNOACTIVATE
    with subprocess.Popen([exe], cwd=work, env={**os.environ, "DRACULA_UI_REVIEW": "1"},
                          startupinfo=startup, creationflags=subprocess.CREATE_NO_WINDOW,
                          stdin=subprocess.DEVNULL, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL) as child:
        try:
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

    def capture(self, name: str, screen: dict, dest: Path) -> dict:
        validate(screen)
        entry = screen["entry"]
        key = (entry, screen["surface"] if self.prepare else None)
        if key not in self.builds:
            folder = Path(tempfile.mkdtemp(dir=self.folder))
            exe = folder / ("review.exe" if os.name == "nt" else "review")
            source = self.prepare(self.project, folder, screen) if self.prepare else self.project
            native.build(source, entry, exe)
            self.builds[key] = exe
        work = Path(tempfile.mkdtemp(dir=self.folder))
        frame = work / "surface.png"
        metadata = self.launch(self.builds[key], work, screen, frame)
        data, width, height = native._png(frame)
        if (metadata["width"], metadata["height"]) != (width, height):
            raise ValueError("Desktop capture dimensions changed during collection")
        with dest.open("xb") as output:
            output.write(data)
        record = {"entry": entry, "surface": screen["surface"], "width": width, "height": height,
                  "content_only": sys.platform == "darwin" or bool(metadata.get("has_frame"))}
        if metadata.get("has_frame"):
            full, _, _ = native._png(work / "window.png")
            framed = dest.with_name("frame." + dest.name)
            with framed.open("xb") as output:
                output.write(full)
            record.update(window_frame=framed.name, frame_sha256=sha256(full).hexdigest())
        return record
