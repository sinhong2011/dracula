"""Compare real PNGs and judge observations from the browser's frame clock."""
from hashlib import sha256
from io import BytesIO
from pathlib import Path
import json
import math
import os
import tempfile


def digest(path):
    return sha256(path.read_bytes()).hexdigest()


def save(path, data):
    """Replace one owned artifact, never follow a link at the destination."""
    with tempfile.NamedTemporaryFile(dir=path.parent, delete=False) as temp:
        temp.write(data)
    try:
        os.replace(temp.name, path)
    finally:
        Path(temp.name).unlink(missing_ok=True)


def save_json(path, value):
    save(path, (json.dumps(value, indent=2, ensure_ascii=False, allow_nan=False) + "\n").encode())


def score(trace):
    """A removed node reads as 0px. An emptied scroll pane can retain padding."""
    frames = trace["frames"]
    expected = trace["expect"]
    if expected not in ("exit", "instant"):
        raise ValueError("Expected exit or instant motion")
    mid = [row for row in frames if 5 < row[1] < frames[0][1] and 0 < row[2] < 1]
    trace["intermediate"] = len(mid)
    error = None
    if not frames or frames[0][1] <= 5 or frames[0][2] <= 0:
        error = "Missing visible starting state"
    elif frames[-1][1] > 5:
        error = "Element did not collapse"
    elif expected == "instant" and any(5 < row[1] < frames[0][1] or 0 < row[2] < 1 for row in frames):
        error = "Motion remained enabled during an instant exit"
    elif expected == "exit" and not mid:
        error = "No sampled frame showed both shrinking and fading"
    elif any(not row[3] for row in frames[1:] if row[1] > 5 and (row[1] < frames[0][1] or row[2] < 1)):
        error = "Content remained interactive during dismissal"
    trace.update(status="failed" if error else "passed", reason=error or "")


def settings(config):
    threshold = config.get("threshold", 0)
    tolerance = config.get("tolerance", 0)
    if type(threshold) not in (float, int) or not math.isfinite(threshold) or not 0 <= threshold <= 1:
        raise ValueError("threshold must be a ratio between 0 and 1")
    if type(tolerance) != int or not 0 <= tolerance <= 255:
        raise ValueError("tolerance must be an integer between 0 and 255")
    return threshold, tolerance


def pixels(reference, image, out, threshold, tolerance):
    try:
        from PIL import Image, ImageChops
    except ImportError as exc:
        raise RuntimeError("PNG comparison needs Pillow. Install with python -m pip install Pillow") from exc
    with Image.open(reference, formats=("PNG",)) as a, Image.open(image, formats=("PNG",)) as b:
        if a.size != b.size:
            return {"status": "incompatible", "reason": f"Baseline {a.size} and capture {b.size} have different dimensions"}
        if math.prod(a.size) > 32_000_000:
            raise ValueError("PNG exceeds the 32 megapixel comparison limit")
        delta = ImageChops.difference(a.convert("RGBA"), b.convert("RGBA"))
        red, green, blue, alpha = delta.split()
        maximum = ImageChops.lighter(ImageChops.lighter(red, green), ImageChops.lighter(blue, alpha))
        mask = maximum.point(lambda n: 255 if n > tolerance else 0)
        changed = mask.histogram()[255]
        count = math.prod(a.size)
        ratio = changed / count
        # Highlight only differing pixels, retaining enough context to locate them.
        diff = b.convert("L").point(lambda n: 32 + n * .42).convert("RGB")
        diff.paste((255, 66, 114), mask=mask)
        buffer = BytesIO()
        diff.save(buffer, format="PNG")
        save(out, buffer.getvalue())
    return {"status": "passed" if ratio <= threshold else "failed", "changed": changed,
            "pixels": count, "ratio": ratio, "threshold": threshold, "tolerance": tolerance,
            "diff": out.name}


def approve(folder, image, record):
    save(folder / image.name, image.read_bytes())
    save_json(folder / (image.stem + ".json"), {
        "sha256": record["sha256"], "scenario": record["scenario"], "run": image.parent.name
    })


def compare(folder, image, record, threshold, tolerance, previous=None):
    ref, meta = folder / image.name, folder / (image.stem + ".json")
    if ref.is_symlink() or (not previous and meta.is_symlink()):
        raise ValueError("Expected regular baseline files")
    if previous is not None:
        prior = next((r for r in previous["screens"] if r["name"] == record["name"]), None)
        if not prior or prior.get("image") != image.name or prior.get("error") or not ref.is_file():
            return {"status": "missing", "reason": "No corresponding capture in the reference run"}
        info = {**prior, "run": previous["id"]}
    elif not ref.is_file() or not meta.is_file():
        return {"status": "missing", "reason": "No baseline. Review the capture before using compare --accept."}
    else:
        info = json.loads(meta.read_text(encoding="utf-8"))
    if digest(ref) != info["sha256"]:
        return {"status": "incompatible", "reason": "Saved baseline changed outside the review workflow"}
    if info["scenario"] != record["scenario"]:
        return {"status": "incompatible", "reason": "Capture settings or steps changed since approval"}
    baseline = image.parent / ("baseline." + image.name)
    save(baseline, ref.read_bytes())
    result = pixels(baseline, image, image.parent / ("diff." + image.name), threshold, tolerance)
    return dict(result, baseline=baseline.name, reference_run=info["run"])
