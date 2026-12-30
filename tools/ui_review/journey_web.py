"""Run declarative journeys against a local WebUI with per-run browser storage."""

from contextlib import ExitStack
import json
from time import monotonic
from urllib.parse import urlsplit

import browser


def _string(value, field):
    if not isinstance(value, str) or not value.strip():
        raise ValueError(f"Expected a non-empty {field}")
    return value


def _integer(value, low=0, high=15000):
    if type(value) is not int or not low <= value <= high:
        raise ValueError(f"Expected an integer from {low} to {high}")
    return value


def _responses(fixture):
    responses = {}
    for name, data in fixture.get("responses", {}).items():
        endpoint = _string(name, "local endpoint").removeprefix("/")
        url = urlsplit(endpoint)
        if not url.path or url.scheme or url.netloc or url.fragment or endpoint.startswith("/"):
            raise ValueError("Fixture responses require local endpoint paths")
        if any(part.startswith(".") for part in browser._relative(url.path).parts):
            raise ValueError("Unsafe fixture endpoint")
        if endpoint in responses:
            raise ValueError("Duplicate fixture endpoint")
        if data in ({"offline": True}, {"loading": True}):
            responses[endpoint] = (next(iter(data)), None)
            continue
        status = 200
        if (isinstance(data, dict) and data.keys() <= {"status", "json"}
                and ("json" in data or type(data.get("status")) is int)):
            status = _integer(data.get("status", 200), 200, 599)
            data = data.get("json")
        body = json.dumps(data, ensure_ascii=False, allow_nan=False)
        responses[endpoint] = (status, "" if status in (204, 205, 304) else body)
    return responses


def _responder(fixture):
    endpoints = _responses(fixture)

    def respond(route, path):
        response = endpoints.get(path) or endpoints.get(path.partition("?")[0])
        if not response or route.request.resource_type not in ("xhr", "fetch"):
            return False
        status, body = response
        if status == "offline":
            route.abort("internetdisconnected")
        elif status != "loading":
            route.fulfill(status=status, body=body, content_type="application/json")
        # A loading fixture intentionally holds the request until this context closes.
        return True

    return respond


def _condition(rule):
    if not isinstance(rule, dict):
        raise ValueError("Expected an assertion object")
    timeout = _integer(rule.get("timeout", 3000))
    if "storage" in rule:
        _string(rule["storage"], "storage key")
        if (rule.keys() - {"storage", "value", "timeout"} or "value" not in rule
                or (rule["value"] is not None and not isinstance(rule["value"], str))):
            raise ValueError("Storage assertions require a string value or null for absence")
        return {"value": rule["value"]}, timeout
    _string(rule.get("selector"), "assertion selector")
    if "frame" in rule:
        _string(rule["frame"], "iframe selector")
    checks = {k: v for k, v in rule.items() if k not in ("selector", "frame", "timeout")}
    if checks.keys() - {"text", "count", "visible", "hidden", "value", "state"}:
        raise ValueError("Unknown assertion condition")
    if "count" in checks:
        _integer(checks["count"], 0, 1000000)
    if any(not isinstance(checks[k], str) for k in ("value", "text") if k in checks):
        raise ValueError("Text and value must be strings")
    if len(checks.keys() & {"hidden", "visible", "state"}) > 1:
        raise ValueError("Choose one visibility condition")
    for key in ("hidden", "visible"):
        if key in checks:
            on = checks.pop(key)
            if type(on) is not bool:
                raise ValueError("Expected boolean visibility")
            checks["state"] = "visible" if on == (key == "visible") else "hidden"
    if checks.get("state", "visible") not in ("visible", "hidden", "attached", "detached"):
        raise ValueError("Invalid assertion state")
    return checks or {"state": "visible"}, timeout


def validate(screen: dict, fixture: dict) -> None:
    browser.validate(screen)
    if not isinstance(fixture, dict) or fixture.keys() - {"storage", "responses"}:
        raise ValueError("Web fixtures support storage and responses")
    for mapping in (screen.get("selectors", {}), screen.get("assertions", {}),
                    fixture.get("storage", {}), fixture.get("responses", {})):
        if not isinstance(mapping, dict) or not all(isinstance(k, str) and k for k in mapping):
            raise ValueError("Expected a named mapping")
    if not all(isinstance(v, str) for v in fixture.get("storage", {}).values()):
        raise ValueError("Fixture storage values must be strings")
    _responses(fixture)
    for selector in screen.get("selectors", {}).values():
        _string(selector, "selector")
    for rule in screen.get("assertions", {}).values():
        _condition(rule)


def _target(page, screen, args):
    def selector(key):
        raw = _string(args.get(key), key)
        return screen.get("selectors", {}).get(raw, raw)
    scope = page.frame_locator(selector("frame")) if "frame" in args else page
    return scope.locator(selector("selector"))


# Inspect one DOM snapshot per poll. Count is for the whole selection, while
# text, value and state must match the same row. No user-provided expressions.
_SAMPLE = """(nodes, wanted) => {
  const visible = el => {
    if (!el || getComputedStyle(el).visibility !== 'visible') return false
    const box = el.getBoundingClientRect()
    return box.width > 0 && box.height > 0
  }
  const sample = el => {
    const row = {}
    if ('count' in wanted) row.count = nodes.length
    if ('text' in wanted) row.text = el?.textContent.trim() ?? null
    if ('value' in wanted) row.value = el?.value ?? null
    if (wanted.state === 'attached' || wanted.state === 'detached')
      row.state = el ? 'attached' : 'detached'
    else if (wanted.state) row.state = visible(el) ? 'visible' : 'hidden'
    return row
  }
  if (wanted.state === 'hidden' && !('text' in wanted || 'value' in wanted))
    return sample(nodes.find(visible) || nodes[0])
  for (const node of nodes) {
    const row = sample(node)
    if (Object.keys(wanted).every(k => row[k] === wanted[k])) return row
  }
  return sample(nodes[0])
}"""


def _expect(page, screen, rule):
    if isinstance(rule, str):
        rule = screen.get("assertions", {}).get(rule, {"selector": rule})
    wanted, timeout = _condition(rule)
    target = None if "storage" in rule else _target(page, screen, rule)
    deadline = monotonic() + timeout / 1000
    while True:
        if target is None:
            actual = {"value": page.evaluate("key => localStorage.getItem(key)", rule["storage"])}
        else:
            actual = target.evaluate_all(_SAMPLE, wanted)
        if actual == wanted or monotonic() >= deadline:
            observed, expected = [json.dumps(d, ensure_ascii=False)[:300] for d in (actual, wanted)]
            return observed, expected, "" if actual == wanted else f"Expectation did not match in {timeout} ms"
        page.wait_for_timeout(40)


def _has_editor(page):
    # insert_text succeeds even when a button or the document has focus.
    return any(frame.evaluate("""() => {
      if (!document.hasFocus()) return false
      let el = document.activeElement
      while (el?.shadowRoot?.activeElement) el = el.shadowRoot.activeElement
      return el?.isContentEditable || (el?.matches('input, textarea') &&
        !el.disabled && !el.readOnly && /^(text|search|url|email|tel|password|number|textarea)$/.test(el.type))
    }""") for frame in page.frames)


def _act(page, screen, action, arg):
    if action == "expect":
        return _expect(page, screen, arg)
    if action == "screenshot":
        return _string(arg, "screenshot name"), "", ""
    if action == "wait" and type(arg) is int:
        arg = {"ms": arg}
    if action == "scroll" and type(arg) is int:
        arg = {"y": arg}
    if isinstance(arg, str):
        arg = {{"type": "text", "press": "key"}.get(action, "selector"): arg}
    if not isinstance(arg, dict):
        raise ValueError(f"Invalid {action} argument")
    if action == "wait" and set(arg) == {"ms"}:
        page.wait_for_timeout(_integer(arg["ms"]))
    elif action == "scroll" and arg and arg.keys() <= {"x", "y"}:
        delta = [_integer(arg.get(k, 0), -100000, 100000) for k in ("x", "y")]
        page.evaluate("([x,y]) => scrollBy({left:x, top:y, behavior:'instant'})", delta)
    else:
        extra = {"click": {"canvas"}, "scroll": set(), "wait": {"state"}, "type": {"text"}, "press": {"key"}}
        if action not in extra or arg.keys() - extra[action] - {"selector", "frame"}:
            raise ValueError(f"Unknown {action} fields")
        target = _target(page, screen, arg) if "selector" in arg or "frame" in arg else None
        if action == "press":
            (target or page.keyboard).press(_string(arg.get("key"), "key"))
        elif action == "type":
            if not isinstance(arg.get("text"), str):
                raise ValueError("Expected text to type")
            if target is not None:
                target.fill(arg["text"])
            else:
                if not _has_editor(page):
                    raise ValueError("Focus an editable field before typing or specify a selector")
                page.keyboard.insert_text(arg["text"])
        elif target is None:
            raise ValueError(f"{action} needs a selector")
        elif action == "wait":
            target.first.wait_for(state=arg.get("state", "visible"))
        elif action == "scroll":
            target.scroll_into_view_if_needed()
        elif "canvas" in arg:
            if arg["canvas"] is not True:
                raise ValueError("Use canvas: true for WASM accessibility overlays")
            browser.click_canvas(page, target)
        else:
            target.click()
    return "completed", "", ""


def run(driver: browser.Browser, screen: dict, fixture: dict, steps: list[dict], evidence) -> None:
    validate(screen, fixture)
    seed = [{"name": k, "value": v} for k, v in fixture.get("storage", {}).items()]
    initial = {"cookies": [], "origins": [{"origin": driver.origin.rstrip("/"), "localStorage": seed}]}
    respond = _responder(fixture)

    def png():
        return page.screenshot(type="png", animations="disabled", caret="hide", scale="css")

    with ExitStack() as stack:
        page, errors, _ = stack.enter_context(driver.session(screen, storage=initial, respond=respond))
        for item in screen.get("steps", []):
            browser._step(page, item)
        evidence.initial(png())
        for index, step in enumerate(steps):
            start = monotonic()
            observed = expected = error = ""
            try:
                action, arg = step["action"], step["argument"]
                if action == "restart":
                    if arg is not True:
                        raise ValueError("restart expects true")
                    if errors:
                        raise RuntimeError(errors[0])
                    saved = page.context.storage_state()
                    stack.close()
                    page, errors, _ = stack.enter_context(driver.session(screen, storage=saved, respond=respond))
                    observed = "restarted"
                else:
                    observed, expected, error = _act(page, screen, action, arg)
            except Exception as exc:
                error = str(exc)[:500] or type(exc).__name__
            image = None
            try:
                image = png()
                if errors and not error:
                    error = f"Page error: {errors[0][:240]}"
            except Exception as exc:
                error = error or str(exc)[:500] or "Screenshot failed"
            elapsed = round((monotonic() - start) * 1000)
            evidence.record(index, image, elapsed, observed=observed, expected=expected, error=error)
            if error:
                return
