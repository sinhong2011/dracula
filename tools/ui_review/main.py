"""Capture and exercise trusted projects. Saved reports run without the app."""
import argparse
from contextlib import ExitStack
from datetime import datetime, timezone
from fnmatch import fnmatchcase
from hashlib import sha256
import json
from pathlib import Path
import platform
import re
import subprocess
import sys
from uuid import uuid4

from compare import approve, compare, digest, save_json, score, settings

HOST = (platform.system() + "-" + platform.machine()).lower()
OUT = "dist/ui-review"


def parser():
    root = argparse.ArgumentParser(prog="dracula ui-review", allow_abbrev=False,
        description="Capture headless Blood, desktop windows or local WebUI screens for offline review.",
        epilog="Python 3.10+. Web: pip install playwright, then playwright install chromium. "
               "Compare: pip install Pillow. Only launch apps in trusted workspaces.")
    commands = root.add_subparsers(dest="action", required=True)
    for action, help_text in (
        ("init", "Create .ui-review/config.json without replacing existing scenarios"),
        ("capture", "Capture configured screens and write a new report"),
        ("interact", "Launch each configured tray app and verify hide, restore and quit"),
        ("journey", "Exercise native or web scenarios with isolated fixtures and step screenshots"),
        ("compare", "Compare screenshots with approved baselines"),
        ("motion", "Capture exit scenarios or inspect --run-id latest"),
        ("report", "Rebuild the offline HTML report from saved evidence"),
    ):
        cmd = commands.add_parser(action, help=help_text, description=help_text, allow_abbrev=False)
        cmd.add_argument("--project", type=Path, help="Path to a project (default: nearest project)")
        cmd.add_argument("--json", action="store_true", help="Print machine-readable results")
        if action == "interact":
            cmd.add_argument("--config", metavar="NAME",
                             help="Use .ui-review/NAME.json (default: desktop if present, otherwise config)")
        elif action == "journey":
            cmd.add_argument("--config", default="journeys", metavar="NAME",
                             help="Use .ui-review/NAME.json (default: journeys)")
            cmd.add_argument("--scenario", "--screen", dest="screen", action="append",
                             help="Scenario name (repeat or comma-separate)")
        elif action in ("init", "capture", "motion"):
            cmd.add_argument("--config", default="config", metavar="NAME",
                             help="Use .ui-review/NAME.json (default: config)")
        if action == "init":
            target = cmd.add_mutually_exclusive_group()
            target.add_argument("--native", action="store_true", help="Blood headless preview")
            target.add_argument("--desktop", action="store_true", help="Launch a real Blood app and capture its window or tray menu")
            target.add_argument("--web", action="store_true", help="Local static site, including WASM")
        if action in ("capture", "motion", "compare", "interact"):
            cmd.add_argument("--screen", action="append", help="Screen name (repeat or comma-separate)")
        if action in ("capture", "motion", "interact", "journey"):
            scope = cmd.add_mutually_exclusive_group()
            scope.add_argument("--changed", action="store_true", help="Select screens affected by local Git changes")
            scope.add_argument("--since", metavar="REV", help="Select screens affected since a Git commit")
        if action in ("motion", "compare", "report"):
            cmd.add_argument("--run-id", help="Saved run name (compare/report default: latest)")
        if action == "compare":
            reference = cmd.add_mutually_exclusive_group()
            reference.add_argument("--accept", action="store_true", help="Approve the selected PNGs as future baselines")
            reference.add_argument("--baseline", metavar="ID", help="Use another run without changing approved baselines")
    return root


def project_path(given):
    path = (given or Path.cwd()).resolve(strict=True)
    if not path.is_dir():
        raise ValueError("Expected a project directory")
    if not given:
        for folder in (path, *path.parents):
            if any((folder / f).is_file() for f in (".ui-review/config.json", ".ui-review/journeys.json", "workspace.blood")):
                return folder
    return path


def inside(root, *parts):
    path = root.joinpath(*parts)
    if path.resolve() != path or not path.is_relative_to(root) or ".." in path.parts:
        raise ValueError(f"Expected a project-local path without links: {path}")
    return path


def valid_name(name):
    if (not isinstance(name, str) or not re.fullmatch(r"[a-zA-Z0-9][a-zA-Z0-9_-]{0,95}", name)
            or re.fullmatch(r"CON|NUL|PRN|AUX|COM[1-9]|LPT[1-9]", name, re.I)):
        raise ValueError(f"Invalid screen or run name: {name!r}")
    return name


def initialize(project, args):
    path = inside(project, ".ui-review", valid_name(args.config) + ".json")
    if path.exists():
        target = read_json(path)["target"]["kind"]
        if any(getattr(args, kind) and target != kind for kind in ("native", "web", "desktop")):
            raise ValueError("Configuration already exists for a different target. Use --config NAME.")
        return {"config": str(path), "created": False}
    root = next((p for p in ("docs", "public", ".", "dist") if (project / p / "index.html").is_file()), None)
    if args.desktop:
        from desktop import configuration
        config = configuration(project)
    elif args.web or (root and not args.native and not (project / "app/preview.blood").exists()):
        root = root or "."
        config = {"target": {"kind": "web", "root": root}, "viewport": [1440, 900],
                  "theme": "dark", "motion": "full", "screens": {
                      "home": {"route": "index.html", "files": ["**" if root == "." else f"{root}/**"],
                               "steps": [{"action": "wait", "selector": "body"}]}}}
    else:
        screens = {name: {"entry": f"{name}.preview.main", "png": f"{name}.png",
                          "files": [f"examples/{name}/**"]} for name in ("starter", "gallery")
                   if (project / f"examples/{name}/preview.blood").is_file()}
        if not screens:
            screens["app"] = {"entry": "app.preview.main", "png": "app.png", "files": ["app/**"]}
        if (project / "examples/motion_preview/main.blood").is_file():
            screens["motion"] = {"entry": "motion_preview.main", "png": "motion.png",
                                 "traceFile": "motion.json", "files": ["examples/motion_preview/**"]}
        config = {"target": {"kind": "native"}, "blast_radius": ["pkg/dracula/**"], "screens": screens}
    path.parent.mkdir(exist_ok=True)
    with path.open("x", encoding="utf-8") as out:
        json.dump({"version": 1, **config}, out, indent=2)
        out.write("\n")
    return {"config": str(path), "created": True, "target": config["target"],
            "screens": list(config["screens"])}


def read_json(path):
    from journey import unique_mapping
    data = json.loads(path.read_text(encoding="utf-8-sig"), object_pairs_hook=unique_mapping)
    if not isinstance(data, dict) or data.get("version") != 1:
        raise ValueError(f"Expected a version 1 JSON object: {path}")
    return data


def git(project, *args, optional=False):
    try:
        result = subprocess.run(["git", *args], cwd=project, capture_output=True, timeout=15)
    except (FileNotFoundError, subprocess.TimeoutExpired):
        if optional:
            return None
        raise RuntimeError("Git required for changed-screen selection")
    if result.returncode:
        if optional:
            return None
        raise ValueError(result.stderr.decode("utf-8", "replace").strip())
    return result.stdout.decode("utf-8", "replace").rstrip("\n")


def changes(project, base):
    ref = git(project, "rev-parse", "--verify", "--end-of-options", base + "^{commit}")
    changed = git(project, "diff", "--no-renames", "--name-only", "--relative", "-z", ref, "--", ".")
    new = git(project, "ls-files", "--others", "--exclude-standard", "-z", "--", ".")
    return {p for p in (changed + new).split("\0") if p and not p.startswith((OUT + "/", ".ui-review/baselines/"))}


def choose(items, requested):
    names = {valid_name(name) for name in items}
    if len({n.lower() for n in names}) != len(names):
        raise ValueError("Screen names must be distinct ignoring case")
    if not requested:
        return names
    # PowerShell script calls can turn a comma-separated argument into a
    # space-separated string when binding the remaining arguments.
    wanted = {name for group in requested for name in re.split(r"[,\s]+", group.strip())}
    if wanted - names:
        raise ValueError("Unknown or unavailable screen: " + ", ".join(sorted(wanted - names)))
    return wanted


def matches(paths, patterns):
    if not isinstance(patterns, list) or not all(isinstance(s, str) for s in patterns):
        raise ValueError("Expected an array of path patterns")
    return {path for path in paths if any(fnmatchcase(path, pat) for pat in patterns)}


def plan(project, config, args):
    screens = config.get("screens")
    if not isinstance(screens, dict) or not screens:
        raise ValueError("Configure at least one named screen")
    chosen = choose(screens, args.screen)
    changed = changes(project, args.since or "HEAD") if args.since or args.changed else None
    shared = matches(changed or set(), config.get("blast_radius", []) + [f".ui-review/{args.config}.json"])
    unmapped = (changed or set()) - shared
    selected = []
    for name, screen in screens.items():
        if not isinstance(screen, dict):
            raise ValueError(f"Expected an object for {name}")
        patterns = screen.get("files", [])
        if args.action == "journey" and "scenario" in screen:
            patterns = patterns + [f".ui-review/{screen['scenario']}"]
        hits = matches(changed or set(), patterns)
        unmapped -= hits
        if name not in chosen or (changed is not None and not hits and not shared):
            continue
        if args.action == "motion" and not screen.get("traceFile") and not any(
                s.get("trace") for s in screen.get("steps", [])):
            continue
        selected.append(name)
    if not selected and changed is None:
        raise ValueError("No matching motion scenarios. Set trace on a browser action or traceFile on a native preview.")
    return selected, sorted(unmapped)


def scenario_id(config, screen):
    # Exclude source paths and pixel policy; those affect selection and verdict, not layout.
    inputs = {key: config[key] for key in ("target", "viewport", "theme", "motion") if key in config}
    inputs["screen"] = {k: v for k, v in screen.items() if k != "files"}
    return sha256(json.dumps(inputs, sort_keys=True).encode()).hexdigest()


def status(record):
    if record.get("error") or any(t["status"] == "failed" for t in record.get("motion", [])):
        return "failed"
    if record.get("interaction"):
        steps = record.get("steps", [])
        return "passed" if steps and all(t["status"] == "passed" for t in steps) else "failed"
    comparison = record.get("comparison")
    if comparison:
        return "passed" if comparison["status"] == "passed" else "failed"
    return "captured"


def capture(project, args):
    interact = args.action == "interact"
    if interact and args.config is None:
        args.config = "desktop" if inside(project, ".ui-review", "desktop.json").is_file() else "config"
    config_path = inside(project, ".ui-review", valid_name(args.config) + ".json")
    if not config_path.is_file():
        if args.action == "journey":
            raise ValueError(f"Create {config_path} with native or web journey scenarios first")
        if interact:
            raise ValueError("Configure your tray app with dracula ui-review init --desktop --config desktop")
        raise ValueError("Run dracula ui-review init first")
    config = read_json(config_path)
    target = config["target"]["kind"]
    if args.action == "journey":
        if target not in ("web", "native"):
            raise ValueError("Journeys require a native or web target")
    elif any("scenario" in s or "journey" in s for s in config["screens"].values() if isinstance(s, dict)):
        raise ValueError("Use ui-review journey for scenario configurations")
    if interact:
        if target != "desktop":
            raise ValueError("Interaction checks require a desktop configuration. Select one with --config NAME.")
        screens = {n: s for n, s in config["screens"].items()
                   if isinstance(s, dict) and s.get("surface") == "tray-menu"}
        if not screens:
            raise ValueError("Configure a tray-menu screen for the app entry you want to exercise.")
        config = dict(config, screens=screens)
    factory = None
    if target == "web":
        import browser as adapter
        factory = adapter.Browser
    elif target == "desktop":
        import desktop as adapter
        factory = adapter.Desktop
    elif target == "native":
        import native as adapter
    else:
        raise ValueError("target.kind must be web, native or desktop")
    selected, unmapped = plan(project, config, args)
    threshold, tolerance = settings(config)
    now = datetime.now(timezone.utc)
    key = now.strftime("%Y%m%dT%H%M%S%fZ-") + uuid4().hex[:6]
    run = inside(project, OUT, key)
    dirty = git(project, "status", "--porcelain", "--", ".", ":(exclude)dist/ui-review/**", optional=True)
    result = {"version": 1, "id": key, "action": args.action, "created": now.isoformat(), "platform": HOST, "config": args.config,
              "commit": git(project, "rev-parse", "HEAD", optional=True),
              "dirty": bool(dirty) if dirty is not None else None,
              "threshold": threshold, "tolerance": tolerance, "unmapped": unmapped,
              "report": f"{OUT}/{key}/index.html", "screens": []}
    run.mkdir(parents=True)
    if args.action == "journey":
        import journey
        journey.run(project, config, run, selected, result)
        return run, result
    with ExitStack() as stack:
        driver = None
        driver_error = None
        for name, screen in config["screens"].items():
            record = {"name": name, "target": target, "status": "skipped"}
            result["screens"].append(record)
            if interact:
                record.update(interaction="tray", entry=screen.get("entry"), surface="tray-menu", steps=[])
            if name not in selected:
                record["reason"] = "Outside selected scope"
                continue
            image = run / f"{name}.png"
            try:
                adapter.validate(screen)
                if factory:
                    if driver_error:
                        raise RuntimeError(driver_error)
                    if driver is None:
                        try:
                            driver = stack.enter_context(factory(project, config))
                        except Exception as exc:
                            driver_error = str(exc) or type(exc).__name__
                            raise
                if interact:
                    record["steps"] = driver.interact(screen)
                else:
                    if driver is None:
                        metadata = adapter.capture(project, config, screen, image)
                    else:
                        metadata = driver.capture(name, screen, image)
                    record.update(metadata, image=image.name, sha256=digest(image), scenario=scenario_id(config, screen))
                    for trace in record.get("motion", []):
                        score(trace)
            except Exception as error:
                # One missing locator or a failed build must not discard other evidence.
                record["error"] = str(error)[:2000] or type(error).__name__
            record["status"] = status(record)
    return run, result


def load_run(project, requested):
    root = inside(project, OUT)
    if requested is None or requested == "latest":
        runs = sorted(p.name for p in root.glob("*") if p.is_dir() and (p / "manifest.json").is_file())
        if not runs:
            raise ValueError("No saved run. Run dracula ui-review capture first.")
        requested = runs[-1]
    run = inside(root, valid_name(requested))
    result = read_json(inside(run, "manifest.json"))
    if result["id"] != run.name or not isinstance(result["screens"], list):
        raise ValueError("Invalid review manifest")
    if result.get("action") == "journey":
        import journey
        for record in result["screens"]:
            journey.verify(run, valid_name(record["name"]), record)
        return run, result
    if result.get("action") == "interact":
        return run, result
    for record in result["screens"]:
        if "image" not in record:
            continue
        image = inside(run, valid_name(record["name"]) + ".png")
        if record["image"] != image.name or not image.is_file() or record.get("sha256") != digest(image):
            record.pop("image")
            record.pop("comparison", None)
            record.update(status="failed", error="Screenshot missing or changed since capture")
    return run, result


def review(project, run, result, args):
    if result.get("action") == "journey":
        raise ValueError("Journey runs contain step evidence. Select a capture with --run-id.")
    if result.get("action") == "interact":
        raise ValueError("Interaction runs have no screenshots or motion samples. Select a capture with --run-id.")
    entries = [r for r in result["screens"] if r["status"] != "skipped"]
    names = choose([r["name"] for r in entries], args.screen)
    chosen = [r for r in entries if r["name"] in names]
    if args.action == "motion":
        chosen = [r for r in chosen if r.get("motion")]
        if not chosen:
            raise ValueError("No recorded motion in the selected screens")
        for record in chosen:
            for trace in record["motion"]:
                score(trace)
            record["status"] = status(record)
        return chosen
    if not chosen:
        raise ValueError("This run has no captures to compare")
    previous = None
    if args.baseline:
        folder, previous = load_run(project, args.baseline)
        if previous.get("action") == "journey":
            raise ValueError("A journey cannot be used as a screenshot baseline")
        if previous.get("action") == "interact":
            raise ValueError("An interaction run cannot be used as a screenshot baseline")
        if folder == run or previous["platform"] != result["platform"]:
            raise ValueError("Choose a different baseline run on the same platform")
    else:
        folder = inside(project, ".ui-review", "baselines", valid_name(result["platform"]), valid_name(result["config"]))
    for record in chosen:
        if "image" not in record or record.get("error"):
            raise ValueError(f"No intact screenshot for {record['name']}. See the capture report.")
        if args.accept and any(t["status"] != "passed" for t in record.get("motion", [])):
            raise ValueError(f"Cannot approve failed capture {record['name']}")
    if args.accept:
        folder.mkdir(parents=True, exist_ok=True)
        for record in chosen:
            approve(folder, run / record["image"], record)
        return chosen
    threshold, tolerance = settings(result)
    for record in chosen:
        image = run / record["image"]
        record["comparison"] = compare(folder, image, record, threshold, tolerance, previous)
        record["status"] = status(record)
    return chosen


def execute(args):
    project = project_path(args.project)
    if args.action == "init":
        return initialize(project, args)
    selected = None
    if args.action in ("capture", "interact", "journey") or (args.action == "motion" and not args.run_id):
        run, result = capture(project, args)
    else:
        if args.action == "motion" and (args.since or args.changed or args.config != "config"):
            raise ValueError("A saved run already identifies its configuration and Git scope")
        run, result = load_run(project, args.run_id)
        if args.action != "report":
            selected = review(project, run, result, args)
            if args.action == "compare" and args.accept:
                return {"id": run.name, "accepted": sorted(r["name"] for r in selected), "platform": result["platform"]}
    if args.action != "report":
        save_json(run / "manifest.json", result)
    from report import write_report
    write_report(run, result)
    # Keep the whole run in the report. A scoped recheck only returns verdicts
    # for the requested checks, independent of earlier failures elsewhere.
    if selected is not None:
        if args.action == "motion":
            selected = [{k: v for k, v in r.items() if k != "comparison"} for r in selected]
            for record in selected:
                record["status"] = "failed" if status(record) == "failed" else "passed"
        return dict(result, screens=selected)
    return result


def show(result, project):
    if "created" in result and type(result["created"]) is bool:
        print(("Created " if result["created"] else "Kept existing ") + result["config"])
        if result.get("target", {}).get("kind") == "native":
            print("Confirm the headless entry and PNG name, then run dracula ui-review capture.")
        if result.get("target", {}).get("kind") == "desktop":
            print("Desktop capture starts real applications. Review each entry before running capture.")
        return
    if "accepted" in result:
        print(f"Approved for {result['platform']}: " + ", ".join(result["accepted"]))
        return
    for record in result["screens"]:
        comp = record.get("comparison", {})
        detail = record.get("error") or comp.get("reason", "")
        if "ratio" in comp:
            percent = "<0.001%" if 0 < comp["ratio"] < 0.00001 else f"{comp['ratio']:.3%}"
            detail = f"{comp['changed']} changed pixels ({percent})"
        print(f"{record['status']:9} {record['name']}  {detail}".rstrip())
        if result.get("action") == "journey":
            for i, step in enumerate(record["steps"], 1):
                timing = f"  {step['ms']} ms" if "ms" in step else ""
                info = step.get("detail") or step.get("observed") or step["argument"]
                print(f"  {i:2} {step['status']:8} {step['action']:12} {info}{timing}")
            for check in record.get("visualChecks", []):
                at = "initial" if check["at"] == "initial" else f"step {check['at']}"
                print(f"     {check['status']:8} {check['name']} ({at})  {check.get('observed', '')}".rstrip())
        if record.get("interaction") == "tray":
            for step in record["steps"]:
                outcome = step.get("observed", "")
                if step["status"] == "failed":
                    outcome += f" (expected {step['expected']})"
                timing = f"{step['ms']} ms" if "ms" in step else ""
                print(f"  {step['status']:8} {step['action']:12} {outcome:10} {timing} {step.get('detail', '')}".rstrip())
        for trace in record.get("motion", []):
            print(f"  {trace['name']} {trace['status']} ({trace['intermediate']} intermediate frames) {trace['reason']}".rstrip())
    if result.get("unmapped"):
        print(f"Unmapped files: {len(result['unmapped'])} (see manifest.json)")
    print("Report:", project / OUT / result["id"] / "index.html")


def main():
    args = parser().parse_args()
    try:
        result = execute(args)
        if args.json:
            print(json.dumps(result, ensure_ascii=False, allow_nan=False))
        else:
            show(result, project_path(args.project))
        return int(any(s["status"] == "failed" for s in result.get("screens", []) if isinstance(s, dict)))
    except (ValueError, TypeError, KeyError, OSError, RuntimeError, ImportError, AttributeError) as error:
        if args.json:
            print(json.dumps({"error": str(error)}))
        else:
            print(f"ui-review: {error}", file=sys.stderr)
        return 2


if __name__ == "__main__":
    sys.exit(main())
