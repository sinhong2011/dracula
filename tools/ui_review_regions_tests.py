"""Run with python -B tools/ui_review_regions_tests.py."""
from io import BytesIO
from pathlib import Path
import sys
import unittest
from unittest.mock import patch

from PIL import Image

sys.path.insert(0, str(Path(__file__).resolve().parent / "ui_review"))
import regions


def png(*icons, scale=1):
    """Render simple glyphs against alternating selected and unselected backgrounds."""
    image = Image.new("RGBA", (8 * len(icons), 8))
    for i, shape in enumerate(icons):
        x = i * 8
        bg, fg = (70, 255) if i == 0 else (32, 195)
        if shape == "inverted-bar":
            bg, fg = fg, bg
        image.paste((bg, bg, bg, 255), (x, 0, x + 8, 8))
        color = (fg, fg, fg, 255)
        if shape in ("bar", "inverted-bar"):
            image.paste(color, (x + 3, 1, x + 5, 7))
        elif shape == "dash":
            image.paste(color, (x + 1, 3, x + 7, 5))
        elif shape == "faint":
            image.paste((bg + 5,) * 3 + (255,), (x + 3, 1, x + 5, 7))
        elif shape == "transparent":
            image.paste((255, 255, 255, 0), (x, 0, x + 8, 8))
            image.paste((0, 0, 0, 0), (x + 3, 1, x + 5, 7))
    out = BytesIO()
    if scale != 1:
        size = tuple(round(v * scale) for v in image.size)
        # Model antialiased fractional edges. Nearest-neighbor rounding at
        # 1.5× gives two otherwise identical bars different physical widths.
        image = image.resize(size, Image.Resampling.BILINEAR)
    image.save(out, format="PNG")
    return out.getvalue()


class RegionTests(unittest.TestCase):
    def setUp(self):
        self.rule = {"name": "Sidebar", "at": "initial", "regions": [[0, 0, 8, 8], [8, 0, 8, 8]]}
        self.screen = {"viewport": [16, 8], "visualChecks": [self.rule]}

    def test_missing_glyphs_fail_despite_different_background_and_opacity(self):
        for scale in (1, 1.5, 2):
            with self.subTest(scale=scale):
                data = png("bar", "bar", scale=scale)
                result, = regions.check(self.screen, "initial", data)
                self.assertEqual(result["status"], "failed")
                self.assertIn("regions 1 and 2", result["observed"])
                self.assertEqual(result["name"], "Sidebar")

    def test_distinct_icons_pass_at_multiple_device_scales(self):
        for scale in (1, 1.5, 2):
            with self.subTest(scale=scale):
                data = png("bar", "dash", scale=scale)
                ok, = regions.check(self.screen, "initial", data)
                self.assertEqual(ok["status"], "passed")
                strict = dict(self.screen, visualChecks=[dict(self.rule, minDifference=.9)])
                result, = regions.check(strict, "initial", data)
                self.assertEqual(result["status"], "failed")
                self.assertIn("90.00%", result["expected"])

    def test_inverted_selection_does_not_disguise_a_repeated_icon(self):
        result, = regions.check(self.screen, "initial", png("bar", "inverted-bar"))
        self.assertEqual(result["status"], "failed")
        self.assertIn("regions 1 and 2", result["observed"])

    def test_smallest_pairwise_difference_includes_non_adjacent_regions(self):
        self.rule["regions"].append([16, 0, 8, 8])
        del self.screen["viewport"]
        result, = regions.check(self.screen, "initial", png("bar", "dash", "bar"))
        self.assertEqual(result["status"], "failed")
        self.assertIn("regions 1 and 3", result["observed"])

    def test_low_contrast_and_invisible_pixels_fail(self):
        for shape in ("blank", "faint", "transparent"):
            with self.subTest(shape=shape):
                result, = regions.check(self.screen, "initial", png("bar", shape))
                self.assertEqual(result["status"], "failed")
                self.assertIn("Region 2 contrast", result["observed"])

    def test_multiple_checks_and_contrast_only(self):
        single = dict(self.rule, regions=[[8, 0, 8, 8]], at=2)
        self.screen["visualChecks"] += [single, dict(single, name="High contrast", minContrast=.9)]
        first, second = regions.check(self.screen, 2, png("bar", "bar"))
        self.assertEqual(first["status"], "passed")
        self.assertEqual(second["status"], "failed")

    def test_only_relevant_checks_need_pillow(self):
        with patch.dict(sys.modules, {"PIL": None}):
            self.assertEqual(regions.check({}, 1, b""), [])
            self.assertEqual(regions.check(self.screen, 1, b""), [])
            with self.assertRaisesRegex(RuntimeError, "Pillow"):
                regions.check(self.screen, "initial", b"")

    def test_bad_configuration(self):
        for change in ({"at": "1"}, {"at": True}, {"at": 0}, {"at": 2}, {"name": ""},
                       {"regions": []}, {"regions": [[-1, 0, 1, 1]]}, {"regions": [[0, 0, False, 1]]},
                       {"regions": [[0, 0, 1, 0]]}, {"regions": [[0, 0, 18, 8]]},
                       {"regions": [[0, 0, 1, 1], [4, 0, 2, 1]]}, {"regions": [[0, 0, 1, 1]] * 2},
                       {"regions": [[0, 0, 1, 1]], "minDifference": .1}, {"minDifference": 0},
                       {"minContrast": float("nan")}, {"minContrast": 2}, {"minContrast": False},
                       {"unexpected": 1}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                regions.validate(dict(self.screen, visualChecks=[{**self.rule, **change}]), 1)
        for change in ({"visualChecks": [self.rule] * 2}, {"viewport": [0, 10]}, {"visualChecks": {}}):
            with self.subTest(change=change), self.assertRaises(ValueError):
                regions.validate({**self.screen, **change})

    def test_outside_actual_image(self):
        result, = regions.check({"visualChecks": [self.rule]}, "initial", png("bar"))
        self.assertEqual(result["status"], "failed")
        self.assertIn("outside", result["observed"])


if __name__ == "__main__":
    unittest.main()
