"""Optional Chrome regression check for real pointer events and CSS in the gallery."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from threading import Thread

from playwright.sync_api import expect, sync_playwright


class Docs(SimpleHTTPRequestHandler):
    def log_message(self, *args):
        pass


def check(page, url, touch):
    page.goto(url + "gallery/?lang=en#tabs")
    for slug in ("tabs", "rating", "radio-group", "tag-group", "stepper", "accordion", "search-field",
                 "swatch-picker", "kbd", "stat-card", "empty-state", "skeleton", "progress-tracker",
                 "button-group", "listbox", "time-picker", "avatar-group", "banner", "collapsible",
                 "bar-chart", "area-chart", "donut-chart", "heatmap", "gauge", "breakdown-chart"):
        page.evaluate("slug => location.hash = slug", slug)
        surface = page.locator(f'#surface[data-component="{slug}"]')
        control = surface.locator("#access input" if slug == "search-field" else "#access button")
        index = 1 if slug in ("tabs", "rating", "swatch-picker", "tag-group", "stepper", "accordion") else 0
        target = control.nth(index)
        expect(target).to_be_visible()
        target.scroll_into_view_if_needed()
        # Blood hit-tests canvas coordinates. DOM click() would bypass the pointer path.
        box = target.bounding_box()
        x, y = box["x"] + box["width"] / 2, box["y"] + box["height"] / 2
        if touch:
            page.touchscreen.tap(x, y)
        else:
            page.mouse.move(x, y)
            page.mouse.down()
            expect(target).to_be_focused()
            expect(target).to_have_css("outline-style", "none")
            page.mouse.up()
        if slug == "banner":
            # Dismissing the announcement replaces the close control.
            expect(target).to_have_attribute("aria-label", "Show banner")
            expect(target).to_have_css("outline-style", "none")
            continue
        expect(target).to_be_focused()
        expect(target).to_have_css("outline-style", "none")
        if not touch:
            page.mouse.move(1, 1)
            expect(target).to_have_css("outline-style", "none")
        if slug in ("tabs", "rating", "radio-group", "swatch-picker", "listbox"):
            page.keyboard.press("ArrowDown" if slug == "listbox" else "ArrowRight")
            following = control.nth(index + 1)
            expect(following).to_be_focused()
            expect(following).to_have_css("outline-style", "solid")
            # Switching back to a pointer must clear keyboard styling again.
            if touch:
                page.touchscreen.tap(x, y)
            else:
                page.mouse.click(x, y)
            expect(target).to_be_focused()
            expect(target).to_have_css("outline-style", "none")
        elif slug == "time-picker":
            expect(page.locator("#example-output")).to_contain_text("10")
            page.keyboard.press("ArrowDown")
            expect(page.locator("#example-output")).to_contain_text("09")
            expect(target).to_have_css("outline-style", "solid")
        elif slug == "search-field":
            page.keyboard.insert_text("Budget")
            expect(target).to_have_value("Budget")


def check_playback(page):
    page.evaluate("location.hash = 'ring'")
    surface = page.locator('#surface[data-component="ring"]')
    plus = surface.locator('#access button[aria-label="+10"]')
    expect(plus).to_be_visible()
    plus.scroll_into_view_if_needed()
    output = page.locator("#example-output")
    expect(output).to_have_text("64%")
    slow = page.locator("[data-speed=slow]")
    off = page.locator("[data-speed=off]")
    slow.click()
    expect(slow).to_have_attribute("aria-pressed", "true")
    box = plus.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
    expect(output).to_have_text("74%")
    page.emulate_media(reduced_motion="reduce")
    expect(slow).to_be_disabled()
    expect(plus).to_be_focused()
    expect(output).to_have_text("74%")
    page.emulate_media(reduced_motion="no-preference")
    expect(slow).to_have_attribute("aria-pressed", "true")
    off.click()
    expect(output).to_have_text("74%")
    page.reload()
    expect(off).to_have_attribute("aria-pressed", "true")
    page.locator("[data-speed=auto]").click()


def main():
    docs = Path(__file__).resolve().parents[2] / "docs"
    with ThreadingHTTPServer(("127.0.0.1", 0), partial(Docs, directory=docs)) as server:
        Thread(target=server.serve_forever, daemon=True).start()
        try:
            with sync_playwright() as pw:
                browser = pw.chromium.launch(channel="chrome")
                for theme in ("light", "dark"):
                    for touch in (False, True):
                        page = browser.new_page(color_scheme=theme, has_touch=touch,
                                                viewport={"width": 390 if touch else 1360, "height": 900})
                        check(page, f"http://127.0.0.1:{server.server_port}/", touch)
                        check_playback(page)
                        page.close()
                        print(theme, "touch" if touch else "mouse", "passed")
                browser.close()
        finally:
            server.shutdown()


if __name__ == "__main__":
    main()
