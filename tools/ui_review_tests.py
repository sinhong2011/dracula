"""Regression checks for the checkout CLI. Run python -B tools/ui_review_tests.py."""
import json
import os
from pathlib import Path
import subprocess
import sys
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch

ROOT = Path(__file__).resolve().parents[1]
sys.path.insert(0, str(ROOT / "tools/ui_review"))
import browser
import desktop
import desktop_macos
import main as review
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
        self.cli("init", "--desktop", code=2)
        self.assertEqual(self.config.read_bytes(), before)
        self.cli("capture", "--screen", "typo", code=2)
        self.cli("init", "--config", "../file", code=2)
        self.cli("report", "--run-id", "../file", code=2)
        self.assertFalse((self.project / "file.json").exists())

    def test_desktop_is_explicit_and_only_accepts_blood_entries(self):
        folder = self.project / "app"
        folder.mkdir()
        (folder / "package.blood").write_text('Package { entry: "app.main" }')
        (folder / "main.blood").write_text("dracula.tray.open(title, show, quit)")
        self.assertEqual(self.cli("init")["target"]["kind"], "web")
        created = self.cli("init", "--config", "desktop", "--desktop")
        self.assertEqual(created["screens"], ["tray-window", "tray-menu"])
        path = Path(created["config"])
        config = json.loads(path.read_text())
        menu = config["screens"]["tray-menu"]
        desktop.validate(menu)
        for change in ({"entry":"../external.main"}, {"entry":"--help"}, {"pid":123},
                       {"surface":"monitor"}, {"command":"something"}, {"png":"elsewhere.png"}):
            with self.assertRaises(ValueError):
                desktop.validate({**menu, **change})
        menu["entry"] = "invalid"
        path.write_text(json.dumps(config))
        run = self.cli("capture", "--config", "desktop", "--screen", "tray-menu", code=1)
        self.assertEqual([s["status"] for s in run["screens"]], ["skipped", "failed"])
        self.assertIn("Blood entry", run["screens"][1]["error"])

    def test_desktop_reuses_binary_and_isolates_each_child(self):
        from PIL import Image
        calls = []
        def launch(exe, work, screen, frame):
            calls.append(work)
            self.assertTrue(exe.parent.is_dir())
            self.assertFalse(frame.exists())
            Image.new("RGB", (3, 2), "red").save(frame)
            window = screen["surface"] == "window"
            if window:
                Image.new("RGB", (6, 5), "black").save(work / "window.png")
            return {"width": 3, "height": 2, "has_frame": window}

        config = {"target": {"kind":"desktop"}}
        with patch("desktop.sys.platform", "win32"), patch("desktop.native.build") as build:
            with desktop.Desktop(self.project, config) as driver:
                driver.launch = launch
                for surface in ("window", "tray-menu"):
                    screen = {"entry":"app.main", "surface":surface}
                    result = driver.capture(surface, screen, self.project / f"{surface}.png")
                    self.assertEqual(result["surface"], surface)
                    self.assertEqual(result["content_only"], surface == "window")
                    if surface == "window":
                        self.assertEqual(result["window_frame"], "frame.window.png")
                        self.assertTrue((self.project / result["window_frame"]).is_file())
                    else:
                        self.assertNotIn("window_frame", result)
                build.assert_called_once()
        self.assertNotEqual(*calls)
        self.assertFalse(any(p.exists() for p in calls))

    def test_interaction_checks_the_whole_sequence_and_requires_an_exit(self):
        good = [{"action": action, "observed": expected, "ms": index * 25}
                for index, (action, expected) in enumerate(desktop.TRAY_STEPS)]
        def judge(observations):
            steps = desktop.assess_tray(observations)
            return review.status({"interaction": "tray", "steps": steps})
        self.assertEqual(judge(good), "passed")
        self.assertEqual(judge(good[:-1]), "failed")
        for state in ("timeout", "error", "visible", "hidden", "missing"):
            self.assertEqual(judge([*good[:-1], dict(good[-1], observed=state)]), "failed")
        for invalid in ({"action":"close"}, {"ms": True}, {"ms": -1}, {"observed":"exited"}):
            self.assertEqual(judge([dict(good[0], **invalid), *good[1:]]), "failed")
        broken = desktop.assess_tray([good[0], dict(good[1], observed="exited", detail="Exited early")])
        self.assertEqual([s["status"] for s in broken], ["passed", "failed"] + ["skipped"] * 4)
        self.assertEqual(broken[1]["detail"], "Exited early")
        self.assertEqual(broken[1]["expected"], "hidden")

    def test_interact_respects_git_scope_and_never_approves_images(self):
        self.web()
        self.cli("interact", code=2)
        folder = self.project / "app"
        folder.mkdir()
        source = folder / "main.blood"
        source.write_text("dracula.tray.open(title, show, quit)")
        (folder / "package.blood").write_text('Package { entry: "app.main" }')
        self.cli("init", "--desktop", "--config", "desktop")
        self.cli("interact", "--screen", "tray-window", code=2)
        def git(*words):
            subprocess.run(["git","-c","user.name=Dracula Test","-c","user.email=test@example.invalid",
                            "-c","commit.gpgsign=false",*words], cwd=self.project, check=True, capture_output=True)
        git("init", "-q")
        git("add", ".")
        git("commit", "-qm", "fixture")
        skipped = self.cli("interact", "--changed")
        self.assertEqual([s["status"] for s in skipped["screens"]], ["skipped"])
        source.write_text("changed")
        observations = [{"action": a, "observed": e, "ms": 10} for a, e in desktop.TRAY_STEPS]
        args = review.parser().parse_args(["interact", "--project", str(self.project), "--since", "HEAD"])
        with patch("desktop.sys.platform", "win32"), patch("desktop.native.build"), \
                patch("desktop._windows", return_value=observations) as run_app:
            result = review.execute(args)
        run_app.assert_called_once()
        self.assertEqual(result["action"], "interact")
        self.assertEqual(result["screens"][0]["status"], "passed")
        self.assertEqual(result["screens"][0]["name"], "tray-menu")
        self.assertNotIn("image", result["screens"][0])
        out = self.project / result["report"]
        self.assertTrue(out.is_file())
        self.assertEqual(list(out.parent.glob("*.png")), [])
        self.assertEqual(self.cli("report")["screens"], result["screens"])
        self.cli("compare", "--accept", code=2)
        self.assertFalse((self.config.parent / "baselines").exists())

    def test_mac_runner_preparation_changes_only_the_private_copy(self):
        runner = ROOT / "pkg/dracula/app.blood"
        original = runner.read_bytes()
        for surface in ("window", "tray-menu"):
            work = self.project / surface
            work.mkdir()
            root = desktop_macos.prepare(ROOT, work, {"entry":"traydemo.main", "surface":surface})
            modified = (root / "pkg/dracula/app.blood").read_text(encoding="utf-8")
            self.assertIn("options.screen_share_private", modified)
            self.assertEqual((root / "pkg/dracula/desktop_macos.m").exists(), surface == "tray-menu")
            self.assertFalse((root / ".git").exists())
        self.assertEqual(original, runner.read_bytes())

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
