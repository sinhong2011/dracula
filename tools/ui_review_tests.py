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
import journey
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
        launcher = os.environ.get("DRACULA_EXECUTABLE") or ROOT / ("dracula.exe" if os.name == "nt" else "dracula")
        cmd = [launcher, "ui-review", *words, "--project", self.project, "--json"]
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

    def journeys(self, screens, fixtures=None, web=False):
        self.config.parent.mkdir(exist_ok=True)
        config = {"version": 1, "target": {"kind": "web", "root": "public"} if web else {"kind": "native"},
                  "viewport": [320, 220], "screens": screens, "fixtures": fixtures or {}}
        (self.config.parent / "journeys.json").write_text(json.dumps(config))

    def test_journey_isolated_native_restarts_and_saved_evidence(self):
        from io import BytesIO
        from PIL import Image
        image = BytesIO()
        Image.new("RGB", (8, 8)).save(image, "PNG")
        data = image.getvalue()
        actions = [{"type": "開發"}, {"restart": True}, {"expect": "saved"},
                   {"expect": {"file": "tasks.txt", "equals": "開發"}}]
        screen = {"entry": "app.test.main", "fixture": "blank", "journey": actions}
        self.journeys({"one": screen, "two": screen}, {"blank": {"files": {"tasks.txt": ""}}})
        dirs = []

        def app(cmd, cwd, stage, timeout):
            dirs.append(cwd)
            self.assertFalse((cwd / "start.png").exists())
            (cwd / "start.png").write_bytes(data)
            i, action, arg = (cwd / "steps.txt").read_text(encoding="utf-8").rstrip("\n").split("\t")
            tasks = cwd / "tasks.txt"
            if action == "type":
                self.assertEqual(i, "1")
                self.assertEqual(tasks.read_bytes(), b"")
                tasks.write_bytes(arg.encode())
            else:
                self.assertEqual((i, action, arg), ("3", "expect", "saved"))
                self.assertEqual(tasks.read_bytes().decode(), "開發")
            (cwd / f"{i}.png").write_bytes(data)
            (cwd / f"{i}.txt").write_bytes("pass\t開發\t9".encode())

        args = review.parser().parse_args(["journey", "--project", str(self.project)])
        with patch("native.build") as build, patch("native._run", side_effect=app):
            result = review.execute(args)
        build.assert_called_once()
        self.assertEqual([s["status"] for s in result["screens"]], ["passed", "passed"])
        self.assertEqual(dirs, [dirs[0], dirs[0], dirs[2], dirs[2]])
        self.assertNotEqual(dirs[0], dirs[2])
        self.assertTrue(all(not p.exists() for p in dirs))
        self.assertEqual(result["screens"][0]["steps"][0]["ms"], 9)
        self.assertEqual(result["screens"], self.cli("report")["screens"])
        self.cli("compare", "--accept", code=2)
        self.cli("motion", "--run-id", "latest", code=2)
        self.cli("capture", "--config", "journeys", code=2)
        folder = (self.project / result["report"]).parent
        (folder / "one.start.png").unlink()
        (folder / "two.03.png").write_bytes(data + b"changed")
        one, two = self.cli("report", code=1)["screens"]
        self.assertIn("missing", one["error"])
        self.assertEqual(two["steps"][2]["status"], "failed")
        self.assertNotIn("image", two["steps"][2])

    def test_journey_native_failure_keeps_evidence_and_prevents_restart(self):
        import base64
        png = base64.b64decode("iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk"
                               "+A8AAQUBAScY42YAAAAASUVORK5CYII=")
        self.journeys({"demo": {"entry": "app.test.main", "journey": [
            {"expect": "count=1"}, {"restart": True}, {"expect": "saved"}]}})
        args = review.parser().parse_args(["journey", "--project", str(self.project)])
        for receipt in ("fail\tcount=0\t3", "pass\nfail", None):
            def app(cmd, cwd, stage, timeout):
                (cwd / "start.png").write_bytes(png)
                (cwd / "1.png").write_bytes(png)
                if receipt:
                    (cwd / "1.txt").write_bytes(receipt.encode())
            with self.subTest(receipt=receipt), patch("native.build"), patch("native._run", side_effect=app) as run:
                screen = review.execute(args)["screens"][0]
                run.assert_called_once()
                self.assertEqual([s["status"] for s in screen["steps"]], ["failed", "skipped", "skipped"])
                self.assertEqual(screen["steps"][0]["image"], "demo.01.png")
                if receipt and receipt.startswith("fail"):
                    self.assertEqual(screen["steps"][0]["observed"], "count=0")

    def test_journey_rejects_invalid_inputs_before_native_launch(self):
        def screen(actions):
            return {"entry": "app.test.main", "journey": actions}
        screens = {
            "escape": {"entry": "app.test.main", "scenario": "../test.yaml"},
            "unknown": {**screen([{"click": "save"}]), "fixture": "unknown"},
            "multi": screen([{"click": "save", "expect": "saved"}]),
            "injected": screen([{"type": "x\n2\tclick\tother"}]),
            "bad-restart": screen([{"restart": 1}]),
            "early": screen([{"expect": {"file": "data.txt", "equals": ""}}, {"type": "a"}]),
            "path": screen([{"expect": {"file": "../data.txt", "equals": ""}}]),
        }
        seeds = {f"seed-{i}": {"files": {name: ""}} for i, name in
                 enumerate(["1.txt", "Steps.txt", "NUL.txt", "../outside.txt", "a:b.json", "a.exe"])}
        screens.update({k: {**screen([{"expect": "ready"}]), "fixture": k} for k in seeds})
        self.journeys(screens, seeds)
        with patch("native.build") as build:
            result = review.execute(review.parser().parse_args(["journey", "--project", str(self.project)]))
        build.assert_not_called()
        self.assertTrue(all(s["status"] == "failed" and s["error"] for s in result["screens"]))

    def test_journey_json_selection_and_yaml_guards(self):
        self.journeys({"demo": {"entry": "app.test.main", "scenario": "scenarios/demo.json"},
                       "other": {"entry": "app.test.main", "journey": [{"click": "save"}]}})
        folder = self.config.parent / "scenarios"
        folder.mkdir()
        src = folder / "demo.json"
        src.write_text('{"name":"demo","steps":[{"expect":"ready"}]}')
        def git(*words):
            subprocess.run(["git", "-c", "user.name=Dracula Test", "-c", "user.email=test@example.invalid",
                            "-c", "commit.gpgsign=false", *words], cwd=self.project, check=True, capture_output=True)
        git("init", "-q")
        git("add", ".")
        git("commit", "-qm", "fixture")
        self.assertEqual(journey._scenario(self.project, "scenarios/demo.json")["name"], "demo")
        src.write_text('{"steps":[{"click":"ok","click":"other"}]}')
        failed, skip = self.cli("journey", "--changed", code=1)["screens"]
        self.assertIn("unique", failed["error"])
        self.assertEqual(skip["status"], "skipped")
        self.cli("journey", "--scenario", "unknown", code=2)
        (self.config.parent / "journeys.json").write_text(
            '{"version":1,"screens":{"a":{"journey":[{"expect":"ok","expect":"lost"}]}}}')
        self.assertIn("unique", self.cli("journey", code=2)["error"])
        try:
            import yaml
        except ModuleNotFoundError:
            return
        for raw in ("steps: &x [*x]", "steps: [{click: ok, click: other}]", "!!python/name:os.system"):
            with self.subTest(raw=raw), self.assertRaises(ValueError):
                (folder / "bad.yaml").write_text(raw)
                journey._scenario(self.project, "scenarios/bad.yaml")

    def test_journey_web_storage_restart_and_failure_isolation(self):
        self.page.write_text("""<meta charset=utf-8><input><output></output><div style="height:440px"></div>
            <script>const field = document.querySelector('input')
            field.value = localStorage.getItem('draft') || ''
            field.onkeydown = e => { if(e.key === 'Enter') localStorage.setItem('draft',field.value) }
            fetch('/api').then(r => r.ok ? r.json() : 'error').catch(() => 'offline')
                .then(v => document.querySelector('output').textContent = v)</script>""")
        fixtures = {"saved": {"storage": {"draft": "old"}, "responses": {"/api": "done"}},
                    "error": {"responses": {"/api": {"status": 503}}},
                    "offline": {"responses": {"/api": {"offline": True}}},
                    "plain": {"responses": {"/api": {"status": "ok"}}}}
        def screen(key, *steps):
            return {"route": "index.html", "fixture": key, "journey": list(steps)}
        def output(text):
            return {"expect": {"selector": "output", "text": text}}
        self.journeys({
            "fail": screen("error", output("error"), {"expect": {"selector": "input", "count": 0, "timeout": 0}},
                           {"restart": True}),
            "draft": screen("saved", output("done"), {"expect": {"selector": "input", "value": "old"}},
                            {"type": {"selector": "input", "text": ""}}, {"click": "input"}, {"type": "開發"},
                            {"press": "Enter"},
                            {"scroll": 100}, {"restart": True}, {"expect": {"storage": "draft", "value": "開發"}},
                            {"expect": {"selector": "input", "value": "開發"}}),
            "isolated": screen("offline", output("offline"), {"expect": {"storage": "draft", "value": None}}),
            "no-focus": screen("plain", output("[object Object]"), {"type": "lost"}),
        }, fixtures, web=True)
        run = self.cli("journey", code=1)
        failed, draft, isolated, unfocused = run["screens"]
        self.assertIn("editable", unfocused["steps"][1]["detail"])
        self.assertEqual([s["status"] for s in failed["steps"]], ["passed", "failed", "skipped"])
        self.assertEqual(failed["steps"][1]["observed"], '{"count": 1}')
        self.assertIn("image", failed["steps"][1])
        self.assertNotIn("image", failed["steps"][2])
        self.assertEqual([draft["status"], isolated["status"]], ["passed", "passed"])
        self.assertIn("data:image/png", (self.project / run["report"]).read_text(encoding="utf-8"))
        self.assertEqual(self.cli("report", code=1)["screens"], run["screens"])

    def test_visual_checks_keep_action_evidence_and_fail_identical_icons(self):
        self.page.write_text("""<style>
            body {margin:0;background:black} i {float:left;width:16px;height:16px;position:relative}
            i::after {content:"";position:absolute;inset:2px 6px;background:white}
            .other::after {inset:6px 2px}
            </style><i></i><i onclick="this.className='other'"></i>""")
        rule = {"name": "Navigation", "regions": [[0, 0, 16, 16], [16, 0, 16, 16]]}
        screen = {"route": "index.html", "journey": [{"click": "i:last-of-type"}, {"expect": ".other"}],
                  "visualChecks": [dict(rule, at="initial"), dict(rule, at=1)]}
        self.journeys({"icons": screen}, web=True)
        run = self.cli("journey", code=1)
        record = run["screens"][0]
        self.assertEqual(record["status"], "failed")
        self.assertEqual([s["status"] for s in record["steps"]], ["passed", "passed"])
        self.assertEqual([s["status"] for s in record["visualChecks"]], ["failed", "passed"])
        self.assertIn("0.00%", record["visualChecks"][0]["observed"])
        self.assertEqual(self.cli("report", code=1)["screens"], [record])
        folder = (self.project / run["report"]).parent
        (folder / record["steps"][0]["image"]).unlink()
        missing = self.cli("report", code=1)["screens"][0]["visualChecks"][1]
        self.assertEqual(missing["status"], "failed")
        self.assertIn("missing", missing["observed"])

    def test_mac_runner_preparation_changes_only_the_private_copy(self):
        runner = ROOT / "pkg/dracula/app.blood"
        manifest = Path("pkg/dracula/package.blood")
        main = Path("examples/traydemo/main.blood")
        original = {path: path.read_bytes() for path in (runner, ROOT / manifest, ROOT / main)}
        for surface in ("window", "tray-menu"):
            work = self.project / surface
            work.mkdir()
            root = desktop_macos.prepare(ROOT, work, {"entry":"traydemo.main", "surface":surface})
            modified = (root / "pkg/dracula/app.blood").read_text(encoding="utf-8")
            self.assertIn("options.screen_share_private", modified)
            self.assertEqual((root / "pkg/dracula/desktop_macos.m").exists(), surface == "tray-menu")
            self.assertFalse((root / ".git").exists())
            if surface == "window":
                self.assertEqual((root / manifest).read_bytes(), original[ROOT / manifest])
                self.assertEqual((root / main).read_bytes(), original[ROOT / main])
                continue
            package = (root / manifest).read_text(encoding="utf-8")
            self.assertEqual(package.count("ffi: Ffi"), 1)
            self.assertEqual(package.count("symbols:"), 1)
            self.assertIn('symbols: ["dracula_linux_font", "dracula_review_menu"]', package)
            self.assertEqual(package.count("links: ["), 1)
            self.assertIn('Link { target: "linux", c_sources: ["font_linux.c"], libs: ["fontconfig"] }', package)
            self.assertIn('target: "macos"', package)
            self.assertIn('c_sources: ["desktop_macos.m"]', package)
            program = (root / main).read_text(encoding="utf-8")
            self.assertIn("dracula.SystemFontHost", program)
            self.assertIn("ui.WindowHost, dracula.ReviewMenu,", program)
        for path, data in original.items():
            self.assertEqual(path.read_bytes(), data)

    def test_mac_menu_preserves_older_named_links_and_rejects_duplicate_targets(self):
        source = '    ffi: Ffi {\n        symbols: []\n        linux: Link { libs: ["fontconfig"] }\n    }'
        prepared = desktop_macos._menu_manifest(source)
        self.assertIn("linux: Link", prepared)
        self.assertIn("macos: Link", prepared)
        self.assertNotIn("links: [", prepared)
        with self.assertRaises(ValueError):
            desktop_macos._menu_manifest('    ffi: Ffi {\n        symbols: []\n        links: [Link { target: "macos" }]\n    }')

    def test_mac_menu_supports_legacy_tray_and_no_ffi(self):
        files = {
            "workspace.blood": "", "package.lock": "", "pkg/dracula_tray/tray_mac.m": "",
            "pkg/dracula/package.blood": 'Package {\n    name: "dracula"\n    deps: []\n}\n',
            "pkg/dracula/app.blood": (ROOT / "pkg/dracula/app.blood").read_text(encoding="utf-8"),
            "app/package.blood": 'Package { entry: "app.main" }',
            "app/main.blood": "provide { ui.WindowHost, dracula.tray.Host } { dracula.tray.open(); dracula.next() }",
        }
        for name, content in files.items():
            path = self.project / name
            path.parent.mkdir(parents=True, exist_ok=True)
            path.write_text(content, encoding="utf-8")
        root = desktop_macos.prepare(self.project, self.site, {"entry":"app.main", "surface":"tray-menu"})
        manifest = (root / "pkg/dracula/package.blood").read_text(encoding="utf-8")
        self.assertEqual(manifest.count("ffi: Ffi"), 1)
        self.assertIn('symbols: ["dracula_review_menu"]', manifest)
        self.assertIn('frameworks: ["AppKit"]', manifest)
        self.assertIn("ui.WindowHost, dracula.ReviewMenu, dracula.tray.Host",
                      (root / "app/main.blood").read_text(encoding="utf-8"))
        with self.assertRaises(ValueError):
            desktop_macos._menu_manifest(manifest)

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
