"""Capture the review child's own Blood window content or AppKit menu content."""

from pathlib import Path
import re
import shutil
import stat

import native


_TRAY_LINK = """            Link {
                target: "macos"
                c_sources: ["desktop_macos.m"], c_flags: ["-fobjc-arc"]
                frameworks: ["AppKit"]
            }"""


def _source(path: Path) -> None:
    info = path.lstat()
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1:
        raise ValueError(f"Expected a regular, unlinked source file for desktop review: {path.name}")


def _package(project: Path, root: Path, name: Path) -> None:
    """Copy direct package sources only. Never walk links or copy project data."""
    directory = project
    for part in name.parts:
        directory = directory / part
        if not stat.S_ISDIR(directory.lstat().st_mode):
            raise ValueError(f"Expected a local desktop package directory: {name}")
    (root / name).mkdir(parents=True, exist_ok=True)
    for source in directory.iterdir():
        if (source.suffix not in (".blood", ".c", ".h", ".m", ".mm", ".cpp")
                or source.name.endswith("_tests.blood") or source.name == "workspace.blood"):
            continue
        _source(source)
        shutil.copyfile(source, root / name / source.name)


def _replace(text: str, marker: str, replacement: str) -> str:
    if text.count(marker) != 1:
        raise ValueError("Unsupported Dracula runner layout for macOS desktop review. Update the local Dracula package.")
    return text.replace(marker, replacement)


def _menu_manifest(text: str) -> str:
    # Older templates had no FFI. Keep all existing platform links in newer ones.
    if not re.search(r"\bffi\s*:", text):
        deps = "    deps: ["
        text = _replace(text, deps, "    ffi: Ffi {\n        symbols: []\n    }\n" + deps)
    symbols = re.findall(r"(?m)^        symbols: \[([^\]\n]*)\]$", text)
    if (len(symbols) != 1 or re.search(r'\b(?:macos\s*:|target\s*:\s*"macos")', text)
            or "dracula_review_menu" in text):
        raise ValueError("Unsupported Dracula FFI layout for macOS menu review.")
    names = symbols[0].strip().rstrip(",")
    names = (names + ", " if names else "") + '"dracula_review_menu"'
    marker = f"        symbols: [{symbols[0]}]"
    replacement = f"        symbols: [{names}]"
    if re.search(r"\blinks\s*:", text):
        links = "        links: ["
        text = _replace(text, links, f"{links}\n{_TRAY_LINK}")
    elif re.search(r"\b(?:linux|windows)\s*:\s*Link\b", text):
        # Older vendored manifests cannot mix named platform fields with links.
        replacement += '\n        macos: Link { c_sources: ["desktop_macos.m"], c_flags: ["-fobjc-arc"], frameworks: ["AppKit"] }'
    else:
        replacement += f"\n        links: [\n{_TRAY_LINK}\n        ]"
    return _replace(text, marker, replacement)


def _workspace(project: Path, folder: Path, entry: str) -> tuple[Path, Path]:
    """Stage only the local Blood packages needed by a review app."""
    native.validate_entry(entry)
    root = folder / "workspace"
    root.mkdir()
    for name in ("workspace.blood", "package.lock"):
        _source(project / name)
        shutil.copyfile(project / name, root / name)

    candidates = [Path("examples") / entry.removesuffix(".main"), Path("app"), Path(".")]
    app = next((p for p in candidates if (project / p / "package.blood").is_file()), None)
    if app is None:
        raise ValueError("macOS desktop review requires a local app or example package")
    _package(project, root, app)
    _package(project, root, Path("pkg/dracula"))
    if (project / "pkg/dracula_tray").exists():
        _package(project, root, Path("pkg/dracula_tray"))
    return root, app


def prepare(project: Path, folder: Path, screen: dict) -> Path:
    """Build a disposable, statically linked one-shot capture of a trusted app."""
    surface = screen["surface"]
    if surface not in ("window", "tray-menu"):
        raise ValueError("Unsupported macOS desktop surface")
    root, app = _workspace(project, folder, screen["entry"])

    source = (root / app / "main.blood").read_text(encoding="utf-8-sig")
    if not any(call in source for call in ("dracula.run(", "dracula.next(")):
        raise ValueError("macOS desktop review requires a single-window dracula.run or dracula.next entry")
    if "dracula.web." in source or "open_headless" in source:
        raise ValueError("Hosted web views and headless runners are unsupported in macOS desktop review")

    # This is a real NSWindow and the normal runner, kept unshown to avoid activating
    # the app. Window.screenshot saves its submitted Metal content, excluding OS
    # decorations, desktop pixels, and separately hosted native views.
    package = root / "pkg/dracula"
    runner = package / "app.blood"
    code = runner.read_text(encoding="utf-8-sig")
    code = _replace(code, "model.visible))", "false))")
    hook = "    let keep = runner.next(mut app,"
    code = _replace(code, hook, "    if options.screen_share_private || !app.visible { return false }\n" + hook)
    capture = 'let _ = runner.with_window(primary) { mut win => let _ = win.screenshot("surface.png") }'
    if surface == "tray-menu":
        if "dracula.tray.open(" not in source or not (root / "pkg/dracula_tray/tray_mac.m").is_file():
            raise ValueError("macOS menu review requires a Dracula tray with AppKit support")
        manifest = package / "package.blood"
        manifest.write_text(_menu_manifest(manifest.read_text(encoding="utf-8-sig")), encoding="utf-8")
        helper = Path(__file__).with_suffix(".m")
        _source(helper)
        shutil.copyfile(helper, package / helper.name)
        code += '\npub extern service ReviewMenu { fn capture() = "dracula_review_menu" }\n'
        code = code.replace("needs { ui.WindowHost }", "needs { ui.WindowHost, ReviewMenu }")
        source, count = re.subn(r"(\bprovide\s*\{[^{}]*\bui\.WindowHost\b)", r"\1, dracula.ReviewMenu", source)
        if count != 1:
            raise ValueError("Expected one window host provider for macOS menu review.")
        (root / app / "main.blood").write_text(source, encoding="utf-8")
        capture = "ReviewMenu.capture()"
    hook = "    if !keep || runner.open_error_count() != 0 { return false }"
    code = _replace(code, hook, hook + "\n    if keep {\n        " + capture + "\n        return false\n    }")
    runner.write_text(code, encoding="utf-8")
    return root


def capture(exe: Path, work: Path, screen: dict, dest: Path) -> dict:
    native._run([exe], work, "macOS desktop review", 15)
    frame = work / "surface.png"
    if not frame.is_file():
        raise RuntimeError(f"No {screen['surface']} content captured. Check the active macOS session, "
                           "tray availability and window visibility. Private windows cannot be reviewed.")
    data, width, height = native._png(frame)
    if dest != frame:
        with dest.open("xb") as output:
            output.write(data)
    return {"width": width, "height": height}
