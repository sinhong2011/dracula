"""Build and run an explicitly selected Blood headless preview from a trusted project."""

import json
import os
from pathlib import Path
import re
import shutil
import stat
import struct
import subprocess
import tempfile
import zlib


def validate_entry(entry: str) -> None:
    if not isinstance(entry, str) or not re.fullmatch(r"(?:[A-Za-z_][A-Za-z0-9_]*\.)+main", entry):
        raise ValueError("Native screens require a Blood entry such as app.preview.main")


def validate(screen: dict) -> None:
    validate_entry(screen.get("entry"))
    # Accept Unicode basenames but never a path, drive, wildcard or Windows device.
    for key, ext in (("png", "png"), ("traceFile", "json")):
        if key == "traceFile" and key not in screen:
            continue
        name = screen.get(key)
        if (not isinstance(name, str) or not re.fullmatch(r"[\w-][\w .-]{0,119}\." + ext, name, re.I)
                or re.fullmatch(r"CON|PRN|AUX|NUL|(?:COM|LPT)[1-9¹²³]", name.split(".")[0].rstrip(), re.I)):
            raise ValueError(f"Native {key} requires a plain .{ext} filename")


def _run(command: list, cwd: Path, stage: str, timeout: int) -> None:
    try:
        result = subprocess.run(command, cwd=cwd, stdin=subprocess.DEVNULL,
                                stdout=subprocess.PIPE, stderr=subprocess.STDOUT,
                                encoding="utf-8", errors="replace", timeout=timeout,
                                creationflags=getattr(subprocess, "CREATE_NO_WINDOW", 0))
    except subprocess.TimeoutExpired as exc:
        raise RuntimeError(f"{stage} timed out after {timeout}s") from exc
    except OSError as exc:
        raise RuntimeError(f"{stage} could not start: {exc}") from exc
    if result.returncode:
        detail = result.stdout.strip()[-4096:]
        raise RuntimeError(f"{stage} exited with code {result.returncode}. {detail}".rstrip())


def _read(path: Path, limit: int) -> bytes:
    try:
        info = path.lstat()
    except FileNotFoundError as exc:
        raise ValueError(f"Native preview did not create {path.name} in its working directory") from exc
    if not stat.S_ISREG(info.st_mode) or info.st_nlink != 1 or info.st_size > limit:
        raise ValueError(f"Expected a regular file up to {limit} bytes for {path.name}")
    return path.read_bytes()


def _traces(path: Path) -> list:
    try:
        traces = json.loads(_read(path, 1 << 20).decode("utf-8"))
    except (UnicodeDecodeError, json.JSONDecodeError, RecursionError) as exc:
        raise ValueError(f"Expected a JSON motion trace in {path.name}") from exc
    if not isinstance(traces, list) or not 1 <= len(traces) <= 16:
        raise ValueError("Expected 1–16 native motion traces")
    names = set()
    for trace in traces:
        if not isinstance(trace, dict) or set(trace) != {"name", "expect", "frames"}:
            raise ValueError("Expected name, expect and frames in each native trace")
        name, frames = trace["name"], trace["frames"]
        if (not isinstance(name, str) or not 1 <= len(name.strip()) <= 80 or name in names
                or trace["expect"] not in ("exit", "instant")):
            raise ValueError("Expected a unique motion name and exit or instant expectation")
        names.add(name)
        if not isinstance(frames, list) or not 2 <= len(frames) <= 1000:
            raise ValueError(f"Expected 2–1000 frames for {name}")
        previous = -1
        for row in frames:
            if (not isinstance(row, list) or len(row) != 4 or type(row[3]) is not bool
                    or any(type(n) not in (int, float) or not 0 <= n <= limit
                           for n, limit in zip(row[:3], (60000, 100000, 1))) or row[0] <= previous):
                raise ValueError(f"Expected increasing [elapsed_ms, height, opacity, inert] frames for {name}")
            previous = row[0]
    return traces


def _png(path: Path) -> tuple[bytes, int, int]:
    return validate_png(_read(path, 128 << 20), path.name)


def validate_png(data: bytes, filename: str) -> tuple[bytes, int, int]:
    if not data.startswith(b"\x89PNG\r\n\x1a\n\0\0\0\rIHDR") or len(data) < 45:
        raise ValueError(f"Invalid PNG header in {filename}")
    width, height = struct.unpack_from(">II", data, 16)
    if not width or not height or width * height > 32_000_000:
        raise ValueError(f"Invalid or excessive screenshot dimensions in {filename}")
    # Check the chunk boundaries and CRCs without requiring an image library.
    view = memoryview(data)
    pos, pixels = 8, 0
    while pos + 12 <= len(data):
        size, tag = struct.unpack_from(">I4s", data, pos)
        end = pos + 8 + size
        if end + 4 > len(data) or zlib.crc32(view[pos + 4:end]) != struct.unpack_from(">I", data, end)[0]:
            break
        pos = end + 4
        if tag == b"IDAT":
            pixels += size
        if tag == b"IEND":
            if pixels and not size and pos == len(data):
                return data, width, height
            break
    raise ValueError(f"Corrupt or truncated screenshot in {filename}")


def build(project: Path, entry: str, exe: Path) -> None:
    validate_entry(entry)
    project = project.resolve()
    if not (project / "workspace.blood").is_file():
        raise ValueError("Native capture requires a Blood workspace with workspace.blood")
    launcher = os.environ.get("DRACULA_EXECUTABLE")
    if launcher:
        _run([launcher, "__review-build", project, entry, exe], exe.parent, "Blood preview build", 300)
        return
    compiler = os.environ.get("BLOOD_EXE") or shutil.which("blood")
    if not compiler:
        raise RuntimeError("Set BLOOD_EXE or run dracula ui-review")
    _run([compiler, "build", entry, "--frozen", "--dev", "-o", exe], project, "Blood preview build", 300)


def capture(project: Path, config: dict, screen: dict, dest: Path) -> dict:
    if config.get("target", {}).get("kind") != "native":
        raise ValueError("To run a Blood preview, explicitly select a native target")
    validate(screen)
    with tempfile.TemporaryDirectory(prefix="dracula-review-") as folder:
        work = Path(folder).resolve()
        exe = work / ("preview.exe" if os.name == "nt" else "preview")
        build(project, screen["entry"], exe)
        _run([exe], work, "Native preview", 30)
        data, width, height = _png(work / screen["png"])
        traces = _traces(work / screen["traceFile"]) if "traceFile" in screen else []
    with dest.open("xb") as output:
        output.write(data)
    return {"entry": screen["entry"], "png": screen["png"], "width": width, "height": height, "motion": traces}
