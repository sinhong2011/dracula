"""Run isolated, declarative journeys and collect verifiable step screenshots."""
from contextlib import ExitStack
from hashlib import sha256
import json
import os
from pathlib import Path
import re
import tempfile

import native
import regions

ACTIONS = {"click", "type", "press", "scroll", "expect", "screenshot", "restart", "wait"}


def unique_mapping(pairs):
    result = {}
    for name, value in pairs:
        if not isinstance(name, str) or name in result:
            raise ValueError(f"Expected unique string keys, got {name!r}")
        result[name] = value
    return result


def _scenario(project, path):
    if not isinstance(path, str) or not re.fullmatch(r"scenarios/[A-Za-z0-9_-]{1,96}\.(?:ya?ml|json)", path):
        raise ValueError("Use a local scenarios/NAME.yaml or scenarios/NAME.json")
    src = project / ".ui-review" / path
    if src.resolve() != src:
        raise ValueError("Scenario files must be inside .ui-review without links")
    raw = native._read(src, 256 << 10).decode("utf-8-sig")
    if path.endswith(".json"):
        return json.loads(raw, object_pairs_hook=unique_mapping)
    try:
        import yaml
    except ImportError as exc:
        raise RuntimeError("Install PyYAML for YAML scenarios or use JSON") from exc

    class Loader(yaml.SafeLoader):
        def construct_mapping(self, node, deep=False):
            return unique_mapping(self.construct_pairs(node, deep=deep))

        def compose_node(self, parent, index):
            if self.check_event(yaml.AliasEvent):
                raise ValueError("YAML aliases are not supported in scenarios")
            return super().compose_node(parent, index)

    try:
        return yaml.load(raw, Loader=Loader)
    except yaml.YAMLError as exc:
        raise ValueError(f"Invalid scenario YAML in {path}: {exc}") from exc


def _display(value):
    return value if isinstance(value, str) else json.dumps(value, ensure_ascii=False, allow_nan=False)


def _parse(project, config, name, screen):
    if "scenario" in screen:
        if "journey" in screen or "fixture" in screen:
            raise ValueError("Set fixture and steps in the referenced scenario only")
        data = _scenario(project, screen["scenario"])
        if not isinstance(data, dict) or data.keys() - {"name", "fixture", "steps"} or data.get("name", name) != name:
            raise ValueError(f"Expected name {name}, fixture and steps in the scenario")
    else:
        data = dict(steps=screen.get("journey"), fixture=screen.get("fixture"))
    fixture = data.get("fixture")
    fixtures = config.get("fixtures", {})
    if fixture is None:
        seed = {}
    elif (not isinstance(fixture, str) or not fixture or not isinstance(fixtures, dict)
          or not isinstance(fixtures.get(fixture), dict)):
        raise ValueError(f"Unknown or invalid fixture {fixture!r}")
    else:
        seed = fixtures[fixture]
    raw = data.get("steps")
    if not isinstance(raw, list) or not 1 <= len(raw) <= 100:
        raise ValueError("Expected 1–100 steps in the scenario or inline journey")
    steps = []
    for index, row in enumerate(raw, 1):
        if not isinstance(row, dict) or len(row) != 1 or not row.keys() <= ACTIONS:
            raise ValueError(f"Expected one known action at step {index}")
        action, arg = next(iter(row.items()))
        if action == "restart" and arg is not True:
            raise ValueError("restart requires true")
        if action == "screenshot" and (not isinstance(arg, str) or not arg.strip()):
            raise ValueError("Expected a screenshot label")
        if len(_display(arg).encode()) > 16384:
            raise ValueError(f"Excessive argument at step {index}")
        steps.append({"action": action, "argument": arg})
    return fixture or "", seed, steps


class Evidence:
    def __init__(self, folder, record, steps, screen):
        self.folder, self.screen = folder, record
        self.index = 0
        regions.validate(screen, len(steps))
        self.config = screen
        if screen.get("visualChecks"):
            if "viewport" in screen:
                record["viewport"] = screen["viewport"]
            record["visualChecks"] = [
                dict(name=rule["name"], at=rule["at"], regions=rule["regions"], status="skipped")
                for rule in screen["visualChecks"]
            ]
        record["steps"] = [dict(action=s["action"], argument=_display(s["argument"]), status="skipped")
                           for s in steps]

    def _check(self, at, png):
        rows = [r for r in self.screen.get("visualChecks", []) if r["at"] == at]
        if not rows:
            return
        # These are independent observations. Keep the rest of the journey so
        # a visual failure doesn't hide later state or prevent a restart.
        try:
            for row, outcome in zip(rows, regions.check(self.config, at, png), strict=True):
                row.update(outcome)
        except (OSError, ValueError, RuntimeError) as exc:
            for row in rows:
                row.update(status="failed", observed=str(exc))

    def _write(self, suffix, data):
        path = self.folder / f"{self.screen['name']}.{suffix}.png"
        native.validate_png(data, path.name)
        with path.open("xb") as output:
            output.write(data)
        return path.name, sha256(data).hexdigest()

    def initial(self, png):
        self.screen["initial"], self.screen["initial_sha256"] = self._write("start", png)
        self._check("initial", png)

    def record(self, index, png, ms=None, observed="", expected="", error=""):
        if index != self.index or "initial" not in self.screen:
            raise ValueError("Out-of-order step evidence")
        step = self.screen["steps"][index]
        if png is not None:
            step["image"], step["sha256"] = self._write(f"{index + 1:02}", png)
            self._check(index + 1, png)
        elif not error:
            error = "Missing step screenshot"
        if ms is not None:
            step["ms"] = ms
        if observed:
            step["observed"] = observed
        if expected:
            step["expected"] = expected
        if error:
            step["detail"] = error
        step["status"] = "failed" if error else "passed"
        self.index += 1


def _filename(value):
    if (not isinstance(value, str) or not re.fullmatch(r"[\w-][\w.-]{0,95}\.(?:txt|json|csv)", value, re.I)
            or re.fullmatch(r"(?:steps|\d+)\.txt", value, re.I)
            or re.fullmatch(r"CON|PRN|AUX|NUL|(?:COM|LPT)[1-9¹²³]", value.split(".")[0], re.I)):
        raise ValueError("Use a plain .txt, .csv or .json data filename outside the journey protocol")
    return value


def _validate_native(screen, seed, steps):
    native.validate_entry(screen.get("entry"))
    if "steps" in screen:
        raise ValueError("Native screens use journey or scenario, without web setup steps")
    files = seed.get("files", {})
    if seed.keys() - {"files"} or not isinstance(files, dict):
        raise ValueError("Native fixtures support a files mapping")
    if len({_filename(key).casefold() for key in files}) != len(files):
        raise ValueError("Duplicate fixture filename")
    if not all(isinstance(v, str) and len(v.encode()) <= 1 << 20 for v in files.values()):
        raise ValueError("Expected UTF-8 fixture strings up to 1 MiB")
    for i, step in enumerate(steps):
        action, arg = step["action"], step["argument"]
        if action == "restart":
            continue
        if action == "expect" and isinstance(arg, dict):
            _filename(arg.get("file"))
            if (set(arg) not in ({"file", "contains"}, {"file", "equals"})
                    or not isinstance(arg.get("equals", arg.get("contains")), str) or arg.get("contains") == ""):
                raise ValueError("File assertions require file and a string equals or nonempty contains")
            if i + 1 < len(steps) and steps[i + 1]["action"] != "restart":
                raise ValueError("Check files at process exit, immediately before restart or at the end")
        elif action == "wait" or not isinstance(arg, str) or re.search(r"[\0\r\n\t]", arg):
            raise ValueError(f"Unsupported native step {i + 1}. Use a single-line string argument")


def _receipt(path):
    line = native._read(path, 65536).decode("utf-8").removesuffix("\n").removesuffix("\r")
    parts = line.split("\t")
    if (parts[0] not in ("pass", "fail") or len(parts) > 3 or re.search(r"[\r\n]", line)
            or (len(parts) == 3 and not re.fullmatch(r"[0-9]{1,10}", parts[2]))):
        raise ValueError(f"Invalid step result in {path.name}")
    return parts[0] == "pass", parts[1] if len(parts) > 1 else "", int(parts[2]) if len(parts) == 3 else None


def _segment(exe, work, steps, start, end, evidence):
    # restart is a process boundary. Keep fixture state, never reuse the previous startup PNG.
    commands = [f"{i + 1}\t{steps[i]['action']}\t{steps[i]['argument']}\n"
                for i in range(start, end) if isinstance(steps[i]["argument"], str)]
    plan = work / "steps.txt"
    plan.unlink(missing_ok=True)
    with plan.open("x", encoding="utf-8", newline="\n") as file:
        file.writelines(commands)
    for i in range(start, end):
        for suffix in ("txt", "png"):
            (work / f"{i + 1}.{suffix}").unlink(missing_ok=True)
    startup = work / "start.png"
    startup.unlink(missing_ok=True)
    process_error = None
    try:
        native._run([exe], work, "Native journey", 60)
    except RuntimeError as exc:
        if not startup.exists():
            raise
        process_error = exc
    png = native._png(startup)[0]
    if start == 0:
        evidence.initial(png)
    else:
        evidence.record(start - 1, png, observed="restarted")
    for i in range(start, end):
        step = steps[i]
        arg, action = step["argument"], step["action"]
        if isinstance(arg, dict):
            raw = native._read(work / arg["file"], 1 << 20).decode("utf-8")
            ok = raw == arg["equals"] if "equals" in arg else arg["contains"] in raw
            observed, ms = f"{arg['file']} {'matched' if ok else 'did not match'}", None
        else:
            image = work / f"{i + 1}.png"
            if process_error and not image.exists():
                raise process_error
            png = native._png(image)[0]
            try:
                ok, observed, ms = _receipt(work / f"{i + 1}.txt")
            except (OSError, ValueError) as exc:
                evidence.record(i, png, error=str(process_error or exc))
                return False
        evidence.record(i, png, ms, observed, _display(arg) if action == "expect" else "",
                        "" if ok else f"{action} failed for {_display(arg)}")
        if not ok:
            return False
    if process_error:
        raise process_error
    return True


def _native(exe, seed, steps, evidence):
    with tempfile.TemporaryDirectory(prefix="dracula-journey-") as tmp:
        work = Path(tmp).resolve()
        for filename, content in seed.get("files", {}).items():
            with (work / filename).open("xb") as output:
                output.write(content.encode())
        start = 0
        for end, step in enumerate(steps):
            if step["action"] == "restart":
                if not _segment(exe, work, steps, start, end, evidence):
                    return
                start = end + 1
        _segment(exe, work, steps, start, len(steps), evidence)


def run(project, config, folder, selected, result):
    target = config["target"]["kind"]
    driver, builds = None, {}
    with ExitStack() as stack:
        temp = Path(stack.enter_context(tempfile.TemporaryDirectory(prefix="dracula-build-"))).resolve()
        for name, screen in config["screens"].items():
            record = {"name": name, "target": target, "status": "skipped", "steps": []}
            result["screens"].append(record)
            if name not in selected:
                record["reason"] = "Outside selected scope"
                continue
            try:
                fixture, seed, steps = _parse(project, config, name, screen)
                record.update(fixture=fixture)
                evidence = Evidence(folder, record, steps, screen)
                if target == "native":
                    _validate_native(screen, seed, steps)
                    entry = record["entry"] = screen["entry"]
                    if entry not in builds:
                        exe = temp / (f"preview-{len(builds)}" + (".exe" if os.name == "nt" else ""))
                        native.build(project, entry, exe)
                        builds[entry] = exe
                    _native(builds[entry], seed, steps, evidence)
                else:
                    import browser
                    import journey_web
                    journey_web.validate(screen, seed)
                    record["route"] = screen.get("route", "")
                    if driver is None:
                        driver = stack.enter_context(browser.Browser(project, config))
                    journey_web.run(driver, screen, seed, steps, evidence)
                record["status"] = "passed" if _passed(record) else "failed"
            except Exception as exc:
                error = str(exc)[:2000] or type(exc).__name__
                record.update(error=error, status="failed")
                if "initial" in record:
                    pending = next((s for s in record["steps"] if s["status"] == "skipped"), None)
                    if pending:
                        pending.update(status="failed", detail=error)


def _passed(record):
    return bool(record["steps"]) and all(item["status"] == "passed"
                                         for item in record["steps"] + record.get("visualChecks", []))


def verify(folder, name, record):
    """Validate the saved manifest against its evidence without launching a target."""
    if record["status"] == "skipped":
        return

    def intact(row, field, checksum, suffix):
        path = folder / f"{name}.{suffix}.png"
        try:
            return (row.get(field) == path.name and
                    sha256(native._read(path, 128 << 20)).hexdigest() == row.get(checksum))
        except (OSError, ValueError):
            return False

    error = "Screenshot missing or changed since capture"
    if ("initial" in record or record["status"] == "passed") and not intact(record, "initial", "initial_sha256", "start"):
        record.pop("initial", None)
        record.update(status="failed", error=error)
    for i, step in enumerate(record["steps"], 1):
        if ("image" in step or step["status"] == "passed") and not intact(step, "image", "sha256", f"{i:02}"):
            step.pop("image", None)
            step.update(status="failed", detail=error)
            record["status"] = "failed"
    for check in record.get("visualChecks", []):
        at = check["at"]
        if at == "initial":
            missing = "initial" not in record
        elif type(at) is int and 1 <= at <= len(record["steps"]):
            missing = "image" not in record["steps"][at - 1]
        else:
            raise ValueError("Invalid visual checkpoint in saved report")
        if missing and check["status"] != "skipped":
            check.update(status="failed", observed=error)
    if not _passed(record):
        record["status"] = "failed"
