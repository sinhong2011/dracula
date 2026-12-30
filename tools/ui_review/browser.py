"""Capture a local static app in a fresh, offline Chromium context per screen."""

import mimetypes
import shutil
from contextlib import ExitStack, contextmanager
from datetime import datetime, timedelta, timezone
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread
from urllib.parse import unquote, urlsplit


def _relative(value):
    if not isinstance(value, str):
        raise ValueError("Expected a relative path")
    path = unquote(value)
    if (path.startswith("/") or "\\" in path or ":" in path or ".." in path.split("/")
            or any(ord(ch) < 32 for ch in path)):
        raise ValueError("Expected a relative path inside the static root")
    return Path(path)


def _handler(root):
    class Static(BaseHTTPRequestHandler):
        def log_message(self, *args):
            pass

        def do_HEAD(self):
            self.do_GET()

        def do_GET(self):
            try:
                if self.headers.get("Host") != "127.0.0.1:%d" % self.server.server_port:
                    return self.send_error(403)
                rel = _relative(urlsplit(self.path).path.removeprefix("/"))
                if any(p.startswith(".") for p in rel.parts):
                    return self.send_error(403)
                path = (root / rel).resolve()
                path.relative_to(root)
                if path.is_dir():
                    path = (path / "index.html").resolve()
                    path.relative_to(root)
                if not path.is_file():
                    return self.send_error(404)
                with path.open("rb") as src:
                    types = {".wasm": "application/wasm", ".js": "text/javascript", ".mjs": "text/javascript"}
                    mime = types.get(path.suffix) or mimetypes.guess_type(str(path))[0]
                    self.send_response(200)
                    self.send_header("Content-Type", mime or "application/octet-stream")
                    self.send_header("Content-Length", str(path.stat().st_size))
                    self.end_headers()
                    if self.command == "GET":
                        shutil.copyfileobj(src, self.wfile)
            except (ValueError, FileNotFoundError):
                self.send_error(404)
            except ConnectionError:
                pass
    return Static


# Required and optional fields for each declarative step.
_FIELDS = {
    "wait": ({"selector"}, {"frame", "state"}),
    "scroll": ({"selector"}, {"frame"}),
    "click": ({"selector"}, {"frame", "trace"}),
    "press": ({"selector"}, {"frame", "trace"}),
    "key": ({"key"}, {"selector", "frame", "trace"}),
    "fill": ({"selector", "value"}, {"frame"}),
    "freeze": (set(), set()),
    "advance": ({"ms"}, set()),
}


def _check_settings(item):
    view = item.get("viewport", [1440, 900])
    if not isinstance(view, list) or len(view) != 2 or any(type(n) is not int or not 1 <= n <= 4096 for n in view):
        raise ValueError("viewport must be [width, height] in CSS pixels (1–4096)")
    if item.get("motion", "full") not in ("full", "reduced") or item.get("theme", "dark") not in ("light", "dark"):
        raise ValueError("Expected motion full/reduced and theme light/dark")


def validate(screen: dict):
    _check_settings(screen)
    route = screen.get("route", "")
    if not isinstance(route, str) or route.startswith(("/", "\\")) or urlsplit(route).scheme or urlsplit(route).netloc:
        raise ValueError("route must be relative to the static root")
    _relative(urlsplit(route).path)
    steps = screen.get("steps", [])
    if not isinstance(steps, list) or len(steps) > 64:
        raise ValueError("Expected a list of up to 64 steps")
    frozen = False
    for step in steps:
        action = step.get("action") if isinstance(step, dict) else None
        if not isinstance(action, str) or action not in _FIELDS:
            raise ValueError("Unknown browser step")
        required, optional = _FIELDS[action]
        if action == "wait" and "ms" in step:
            required, optional = {"ms"}, set()
        if not required.issubset(step) or step.keys() - required - optional - {"action"}:
            raise ValueError(f"Invalid fields for {action}")
        for key in ("selector", "frame", "value", "key"):
            if key in step and (not isinstance(step[key], str) or (key != "value" and not step[key])):
                raise ValueError(f"Expected string {key} for {action}")
        if "frame" in step and "selector" not in step:
            raise ValueError("frame requires a selector")
        if step.get("state", "visible") not in ("visible", "hidden", "attached", "detached"):
            raise ValueError("Invalid wait state")
        if "ms" in step and (type(step["ms"]) is not int or not 0 <= step["ms"] <= 15000):
            raise ValueError("Expected 0–15000 milliseconds")
        if action == "freeze":
            if frozen:
                raise ValueError("Clock already frozen")
            frozen = True
        if action == "advance" and not frozen:
            raise ValueError("advance requires a prior freeze step")
        if "trace" in step:
            trace = step["trace"]
            if (frozen or not isinstance(trace, dict) or set(trace) - {"name", "selector", "expect", "duration"}
                    or any(not isinstance(trace.get(k), str) or not trace[k] for k in ("name", "selector"))
                    or trace.get("expect") not in ("exit", "instant")
                    or type(trace.get("duration", 450)) is not int or not 50 <= trace.get("duration", 450) <= 1500):
                raise ValueError("A trace needs name, selector, expect (exit/instant) and a running clock")


# Retain the original element even when a replacement matches the same selector.
# Sample synchronously before input and at the end, including instant removal.
_RECORDER = """el => {
  const frames = [], start = performance.now()
  let raf
  function sample() {
    const ms = frames.length ? Math.round(performance.now() - start) : 0
    const height = Math.round(el.getBoundingClientRect().height * 100) / 100
    const opacity = el.isConnected ? +Number(getComputedStyle(el).opacity).toFixed(3) : 0
    frames.push([ms, height, opacity, !!el.inert])
  }
  function tick() {
    sample()
    if (el.isConnected && frames.length < 180) raf = requestAnimationFrame(tick)
  }
  tick()
  return () => { cancelAnimationFrame(raf); sample(); return frames }
}"""


def click_canvas(page, target):
    """The WASM accessibility overlay identifies the actual canvas coordinates."""
    target.wait_for()
    target.scroll_into_view_if_needed()
    box = target.bounding_box()
    if not box:
        raise ValueError("Cannot press a hidden control")
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def _step(page, step):
    action = step["action"]
    if action == "freeze":
        start = datetime(2025, 1, 1, tzinfo=timezone.utc)
        page.clock.install(time=start)
        page.clock.pause_at(start + timedelta(seconds=10))
        return
    if action == "advance":
        page.clock.run_for(step["ms"])
        return
    if action == "wait" and "ms" in step:
        page.wait_for_timeout(step["ms"])
        return

    scope = page.frame_locator(step["frame"]) if "frame" in step else page
    target = scope.locator(step["selector"]) if "selector" in step else None
    if action == "wait":
        target.first.wait_for(state=step.get("state", "visible"))
        return
    if action == "fill":
        target.fill(step["value"])
        return
    if target:
        target.wait_for()
        target.scroll_into_view_if_needed()
    if action == "scroll":
        return
    trace = step.get("trace")
    if trace:
        recorder = page.locator(trace["selector"]).evaluate_handle(_RECORDER)
    if action == "key":
        (target or page.keyboard).press(step["key"])
    elif action == "click":
        target.click()
    else:
        click_canvas(page, target)
    if trace:
        page.wait_for_timeout(trace.get("duration", 450))
        frames = recorder.evaluate("stop => stop()")
        recorder.dispose()
        return {"name": trace["name"], "frames": frames, "expect": trace["expect"]}


class Browser:
    def __init__(self, project: Path, config: dict):
        _check_settings(config)
        self.config = config
        project = project.resolve()
        self.root = (project / _relative(config["target"]["root"])).resolve()
        self.root.relative_to(project)
        if not self.root.is_dir():
            raise ValueError("Static root must be a directory inside this project")

    def __enter__(self):
        try:
            from playwright.sync_api import Error, sync_playwright
        except ImportError as exc:
            raise RuntimeError("Web capture needs Python Playwright and Chrome or Chromium") from exc
        with ExitStack() as stack:
            engine = stack.enter_context(sync_playwright())
            args = ["--disable-background-networking", "--force-color-profile=srgb",
                    "--host-resolver-rules=MAP * ~NOTFOUND, EXCLUDE 127.0.0.1", "--no-proxy-server"]
            try:
                self.browser = engine.chromium.launch(channel="chrome", args=args)
            except Error:
                self.browser = engine.chromium.launch(args=args)
            stack.callback(self.browser.close)
            server = stack.enter_context(ThreadingHTTPServer(("127.0.0.1", 0), _handler(self.root)))
            self.origin = f"http://127.0.0.1:{server.server_port}/"
            thread = Thread(target=server.serve_forever, args=(0.05,), daemon=True)
            thread.start()
            stack.callback(thread.join)
            stack.callback(server.shutdown)
            self.stack = stack.pop_all()
        return self

    def __exit__(self, *args):
        self.stack.close()

    @contextmanager
    def session(self, screen, *, storage=None, respond=None):
        """Use the same isolation for single captures and multi-step journeys."""
        validate(screen)
        options = {**self.config, **screen}
        width, height = options.get("viewport", [1440, 900])
        route = screen.get("route", "")
        theme = options.get("theme", "dark")
        reduced = options.get("motion") == "reduced"
        errors = []
        context = self.browser.new_context(
            viewport={"width": width, "height": height}, device_scale_factor=1, locale="en-US",
            timezone_id="UTC", color_scheme=theme, reduced_motion="reduce" if reduced else "no-preference",
            service_workers="block", accept_downloads=False, storage_state=storage,
        )

        def intercept(request):
            url = request.request.url
            if not url.startswith(self.origin):
                request.abort()
            elif not respond or not respond(request, url[len(self.origin):]):
                request.continue_()

        try:
            context.route("**/*", intercept)
            context.route_web_socket("**/*", lambda ws: ws.close())
            page = context.new_page()
            page.set_default_timeout(10000)
            page.on("pageerror", lambda error: errors.append(str(error)))
            response = page.goto(self.origin + route, wait_until="load")
            if not response or not response.ok:
                raise RuntimeError("Local route failed to load")
            yield page, errors, {"route": route, "width": width, "height": height, "viewport": [width, height],
                                 "theme": theme, "reduced_motion": reduced}
        finally:
            context.close()

    def capture(self, name: str, screen: dict, dest: Path) -> dict:
        traces = []
        with self.session(screen) as (page, errors, metadata):
            for step in screen.get("steps", []):
                result = _step(page, step)
                if result:
                    traces.append(result)
            page.evaluate("() => document.fonts.ready.then(() => true)")
            data = page.screenshot(type="png", animations="disabled", caret="hide", scale="css")
            if errors:
                raise RuntimeError(f"{name}: page error: {errors[0][:220]}")
            with dest.open("xb") as out:
                out.write(data)
        return {**metadata, "motion": traces}
