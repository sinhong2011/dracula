"""Regression checks for the checkout CLI. Run python -B tools/ui_review_tests.py."""
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/ui_review"))
import browser
import native
from compare import pixels, score
from report import write_report


class ReviewTests(unittest.TestCase):
    def setUp(self):
        temp = TemporaryDirectory(prefix="review app ")
        self.addCleanup(temp.cleanup)
        self.project = Path(temp.name).resolve()
        self.site = self.project / "public"
        self.site.mkdir()
        self.config = self.project / ".ui-review/config.json"
        self.page = self.site / "index.html"
        self.page.write_text('<body style="background:white;margin:0"><button>Open</button></body>')

    def cli(self, *words, code=0):
        env = {**os.environ, "DRACULA_PYTHON": sys.executable}
        cmd = ["pwsh", "-NoProfile", "-File", ROOT / "dracula.ps1", "-GlobalCli",
               "ui-review", *words, "--project", self.project, "--json"]
        result = subprocess.run(cmd, cwd=self.site, env=env, capture_output=True, encoding="utf-8", timeout=75)
        self.assertEqual(result.returncode, code, result.stdout + result.stderr)
        return json.loads(result.stdout)

    def web(self):
        self.assertTrue(self.cli("init", "--web")["created"])
        config = json.loads(self.config.read_text())
        config["viewport"] = [180, 120]
        self.config.write_text(json.dumps(config))
        return config

    def test_init_is_non_destructive_and_rejects_escape(self):
        self.web()
        before = self.config.read_bytes()
        self.assertFalse(self.cli("init")["created"])
        self.cli("init", "--native", code=2)
        self.assertEqual(self.config.read_bytes(), before)
        self.cli("capture", "--screen", "typo", code=2)
        self.cli("init", "--config", "../file", code=2)
        self.cli("report", "--run-id", "../file", code=2)
        self.assertFalse((self.project / "file.json").exists())

    def test_capture_compare_accept_and_drift(self):
        self.web()
        first = self.cli("capture")
        self.assertEqual(first["screens"][0]["status"], "captured")
        output = self.project / first["report"]
        self.assertTrue(output.is_file())
        self.assertIn("data:image/png", output.read_text(encoding="utf-8"))
        no_ref = self.cli("compare", code=1)
        self.assertEqual(no_ref["screens"][0]["comparison"]["status"], "missing")
        self.assertEqual(self.cli("compare", "--accept")["accepted"], ["home"])
        self.assertEqual(self.cli("compare")["screens"][0]["comparison"]["changed"], 0)
        self.page.write_text('<body style="background:black">Different</body>')
        second = self.cli("capture")
        self.assertNotEqual(first["id"], second["id"])
        failed = self.cli("compare", "--baseline", first["id"], code=1)
        comparison = failed["screens"][0]["comparison"]
        self.assertGreater(comparison["ratio"], .5)
        out = (self.project / second["report"]).parent
        self.assertTrue((out / comparison["diff"]).is_file())
        self.assertEqual(self.cli("compare", "--run-id", first["id"])["screens"][0]["status"], "passed")
        (out / "home.png").write_bytes(b"tampered")
        self.assertIn("changed", self.cli("report", code=1)["screens"][0]["error"])
        self.cli("compare", "--accept", code=2)
        self.cli("compare", "--run-id", first["id"])

    def test_scoped_results_and_saved_motion_do_not_inherit_other_failures(self):
        config = self.web()
        self.page.write_text("""<body><button onclick="document.querySelector('section').remove()">Close</button>
            <section style="height:64px">Content</section></body>""")
        config["screens"]["close"] = {"route":"index.html", "steps":[
            {"action":"click", "selector":"button", "trace":{
                "name":"dismiss", "selector":"section", "expect":"instant", "duration":80}}]}
        self.config.write_text(json.dumps(config))
        first = self.cli("capture")
        self.cli("compare", code=1)
        motion = self.cli("motion", "--run-id", first["id"])
        self.assertEqual([s["name"] for s in motion["screens"]], ["close"])
        self.assertEqual(motion["screens"][0]["motion"][0]["status"], "passed")
        self.cli("compare", "--accept", "--screen", "home")
        self.assertEqual(len(self.cli("compare", "--screen", "home")["screens"]), 1)
        self.cli("report", code=1)
        self.cli("init", "--web", "--config", "alt")
        self.cli("capture", "--config", "alt")
        self.cli("compare", "--accept")
        self.cli("compare", "--screen", "home", "--run-id", first["id"])

    def test_git_scope_and_capture_failure_isolation(self):
        config = self.web()
        config["blast_radius"] = ["shared/*"]
        config["screens"]["missing"] = {"route": "missing.html", "files": ["extra/*"]}
        self.config.write_text(json.dumps(config))
        def git(*words):
            subprocess.run(["git","-c","user.name=Dracula Test","-c","user.email=test@example.invalid",
                            "-c","commit.gpgsign=false",*words], cwd=self.project, check=True, capture_output=True)
        git("init", "-q")
        git("add", ".")
        git("commit", "-qm", "fixture")
        self.page.write_text("<body>Hello</body>")
        (self.project / "other.txt").write_text("unknown")
        run = self.cli("capture", "--since", "HEAD")
        self.assertEqual([s["status"] for s in run["screens"]], ["captured", "skipped"])
        self.assertEqual(run["unmapped"], ["other.txt"])
        (self.project / "shared").mkdir()
        (self.project / "shared/colors").write_text("new")
        run = self.cli("capture", "--changed", code=1)
        self.assertEqual([s["status"] for s in run["screens"]], ["captured", "failed"])
        self.assertTrue((self.project / run["report"]).exists())
        self.cli("compare", "--accept", code=2)

    def test_channel_and_fraction_thresholds(self):
        from PIL import Image
        a, b, diff = (self.project / f"{n}.png" for n in ["a","b","diff"])
        img = Image.new("RGBA", (10,10), "white")
        img.save(a)
        img.putpixel((0,0), (255,253,255,255))
        img.save(b)
        self.assertEqual(pixels(a,b,diff,0,1)["status"], "failed")
        self.assertEqual(pixels(a,b,diff,.01,0)["status"], "passed")
        self.assertEqual(pixels(a,b,diff,0,2)["changed"], 0)
        img.resize((9,9)).save(b)
        self.assertEqual(pixels(a,b,diff,0,0)["status"], "incompatible")

    def test_offline_report_and_input_guards(self):
        secret = b"\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDRprivate info"
        (self.project / "secret.png").write_bytes(secret)
        html = write_report(self.site, {"screens":[{"name":"</script><img id=inject>",
                           "image":"../secret.png", "status":"failed"}]}).read_text(encoding="utf-8")
        self.assertNotIn("<img id=inject>", html)
        self.assertNotIn("cHJpdmF0ZSBpbmZv", html)
        for route in ("../secret", "https://example.invalid", "%2e%2e/secret"):
            with self.assertRaises(ValueError):
                browser.validate({"route":route})
        with self.assertRaises(ValueError):
            browser.validate({"steps":[{"action":"eval","code":"untrusted"}]})
        with self.assertRaises(ValueError):
            native.validate({"entry":"app.preview.main","png":"../app.png"})

    def test_motion_requires_real_change_and_disabled_input(self):
        start, end = [0, 180, 1, False], [240, 0, 0, True]
        mid = [90, 56, .45, True]
        for expect, frames, status in [
            ("exit", [start,mid,end], "passed"), ("exit", [start,end], "failed"),
            ("instant", [start,end], "passed"), ("instant", [start,mid,end], "failed"),
            ("exit", [start,mid,start], "failed"),
            ("exit", [start,[90,56,.45,False],end], "failed"),
            ("exit", [start,[15,180,.85,False],mid,end], "failed"),
        ]:
            trace = {"expect":expect,"frames":frames}
            score(trace)
            self.assertEqual(trace["status"], status)


if __name__ == "__main__":
    unittest.main()
