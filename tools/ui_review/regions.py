"""Opt-in checks for missing or repeated shapes in equal-sized screenshot regions."""
from io import BytesIO
from itertools import combinations


_DEFAULTS = {"minDifference": .05, "minContrast": .10}


def validate(screen, step_count=None):
    """Validate before launch, including steps loaded from an external scenario."""
    checks = screen.get("visualChecks", [])
    if not isinstance(checks, list) or len(checks) > 32:
        raise ValueError("Expected an array of at most 32 visualChecks")
    if not checks:
        return
    viewport = screen.get("viewport")
    if "viewport" in screen and (not isinstance(viewport, list) or len(viewport) != 2
                                 or any(type(n) is not int or n <= 0 for n in viewport)):
        raise ValueError("Expected a positive integer viewport [width, height]")
    seen = set()
    for rule in checks:
        if not isinstance(rule, dict) or rule.keys() - {"name", "at", "regions", *_DEFAULTS}:
            raise ValueError("Expected a visual check with name, at and regions")
        name, at, boxes = rule.get("name"), rule.get("at"), rule.get("regions")
        if at != "initial" and (type(at) is not int or not 1 <= at <= (100 if step_count is None else step_count)):
            raise ValueError("Visual check at must be initial or a 1-based journey step")
        if not isinstance(name, str) or not name.strip() or len(name) > 100 or (at, name) in seen:
            raise ValueError("Expected a unique visual check name of 1–100 characters per step")
        seen.add((at, name))
        for key, default in _DEFAULTS.items():
            value = rule.get(key, default)
            if type(value) not in (float, int) or not 0 < value <= 1:
                raise ValueError(f"{key} must be a ratio greater than zero and at most one")
        if not isinstance(boxes, list) or not 1 <= len(boxes) <= 64:
            raise ValueError(f"{name} needs 1–64 regions")
        if len(boxes) == 1 and "minDifference" in rule:
            raise ValueError("minDifference requires at least two regions")
        for i, box in enumerate(boxes):
            if (not isinstance(box, list) or len(box) != 4 or any(type(n) is not int for n in box)
                    or min(box[:2]) < 0 or min(box[2:]) <= 0):
                raise ValueError(f"{name} needs integer regions [x, y, width, height] with positive size")
            if box[2:] != boxes[0][2:] or box in boxes[:i]:
                raise ValueError(f"{name} needs distinct regions of equal size")
            x, y, w, h = box
            if viewport and (x + w > viewport[0] or y + h > viewport[1]):
                raise ValueError(f"{name} region {i + 1} is outside the viewport")


def check(screen, at, png_bytes):
    """Measure the weakest contrast and closest pair of normalized luminance patterns."""
    validate(screen)
    rules = [rule for rule in screen.get("visualChecks", []) if rule["at"] == at]
    if not rules:
        return []
    try:
        from PIL import Image, ImageChops, ImageOps, ImageStat
    except ImportError as exc:
        raise RuntimeError("Visual checks need Pillow. Install with python -m pip install Pillow") from exc

    def evaluate(rule):
        boxes = rule["regions"]
        minimum = rule.get("minContrast", _DEFAULTS["minContrast"])
        difference = rule.get("minDifference", _DEFAULTS["minDifference"])
        expected = f"Contrast ≥ {minimum:.2%}"
        if len(boxes) > 1:
            expected += f", pairwise difference ≥ {difference:.2%}"
        result = {"name": rule["name"], "expected": expected, "status": "failed"}
        samples, contrasts = [], []
        for i, (x, y, w, h) in enumerate(boxes, 1):
            if x + w > width or y + h > height:
                return dict(result, observed=f"Region {i} is outside the screenshot")
            # Round both edges independently at fractional device scale factors.
            left, top = round(x * sx), round(y * sy)
            right, bottom = round((x + w) * sx), round((y + h) * sy)
            if right <= left or bottom <= top:
                return dict(result, observed=f"Region {i} is smaller than one screenshot pixel")
            region = image.crop((left, top, right, bottom)).convert("RGBA")
            gray = ImageChops.multiply(region.convert("L"), region.getchannel("A"))
            low, high = gray.getextrema()
            contrasts.append(((high - low) / 255, i))
            # Stretch each crop separately to remove flat backgrounds and opacity
            # differences. Match reversed foregrounds on selected rows as well.
            shape = ImageOps.autocontrast(gray)
            if sum(shape.getpixel(corner) for corner in ((0, 0), (-1, 0), (0, -1), (-1, -1))) > 510:
                shape = ImageOps.invert(shape)
            # Bound the cost of pairwise comparisons on large crops.
            size = min(64, max(1, round(w * sx))), min(64, max(1, round(h * sy)))
            samples.append(shape.resize(size))

        contrast, index = min(contrasts)
        observed = f"Region {index} contrast {contrast:.2%}"
        if contrast < minimum:
            return dict(result, observed=observed)
        if len(samples) > 1:
            score, a, b = min((ImageStat.Stat(ImageChops.difference(p, q)).mean[0] / 255, i, j)
                              for (i, p), (j, q) in combinations(enumerate(samples, 1), 2))
            observed += f", regions {a} and {b} difference {score:.2%}"
            if score < difference:
                return dict(result, observed=observed)
        return dict(result, observed=observed, status="passed")

    with Image.open(BytesIO(png_bytes), formats=("PNG",)) as image:
        if image.width * image.height > 32_000_000:
            raise ValueError("PNG exceeds the 32 megapixel comparison limit")
        width, height = screen.get("viewport", image.size)
        sx, sy = image.width / width, image.height / height
        return [evaluate(rule) for rule in rules]
