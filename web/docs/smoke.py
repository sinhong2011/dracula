"""Test the published site, including same-origin links outside the Solid router."""
import re
import sys
from pathlib import Path
from urllib.parse import unquote, urlsplit

from playwright.sync_api import expect, sync_playwright


DOCS = Path(__file__).resolve().parents[2] / "docs"
SITE = "https://sinhong2011.github.io/dracula/"
GUIDE = SITE + "guide/"


def local(route):
    """Serve local files at the real Pages origin without contacting GitHub."""
    url = route.request.url
    if not url.startswith(SITE):
        return route.abort()
    path = (DOCS / unquote(urlsplit(url).path.removeprefix("/dracula/"))).resolve()
    if not path.is_relative_to(DOCS):
        return route.abort()
    if path.is_dir():
        path /= "index.html"
    if not path.is_file():
        return route.fulfill(status=404, body="Missing " + url)
    route.fulfill(path=path)


def search(page, query, heading):
    page.locator("html[data-ashlar-hydrated]").wait_for()
    page.keyboard.press("Control+k")
    box = page.locator('[role="dialog"] input').first
    expect(box).to_be_focused()
    box.fill(query)
    box.press("Enter")
    expect(page.locator("h1")).to_have_text(heading)


def run(browser, live):
    ctx = browser.new_context(viewport={"width": 1366, "height": 900},
                              permissions=["clipboard-read", "clipboard-write"])
    if not live:
        ctx.route("**/*", local)
    errors = []
    page = ctx.new_page()
    page.set_default_timeout(15000)
    page.on("pageerror", lambda error: errors.append(str(error)))
    page.on("response", lambda r: errors.append(f"{r.status} {r.url}") if r.status >= 400 else None)
    page.goto(SITE)
    page.locator('#navLinks a[href="guide/"]').click()
    expect(page.locator("h1")).to_have_text("Introduction")
    search(page, "Switch", "Switch")
    current = page.locator('[data-docs-sidebar] a[aria-current="page"]')
    expect(current).to_have_text("Switch")
    expect(current).to_be_in_viewport()
    page.reload()
    page.locator("html[data-ashlar-hydrated]").wait_for()
    page.get_by_role("button", name="Copy page", exact=True).click()
    expect(page.get_by_text("Copied", exact=True).first).to_be_visible()
    assert "pub fn toggle" in page.evaluate("navigator.clipboard.readText()")

    preview = page.frame_locator("iframe.preview")
    switch = preview.get_by_role("switch")
    expect(switch).to_be_checked()
    page.locator(".languages summary").click()
    # Blood receives pointer events on the surface beneath the accessibility node.
    rect = switch.bounding_box()
    page.mouse.click(rect["x"] + rect["width"] / 2, rect["y"] + rect["height"] / 2)
    expect(switch).not_to_be_checked()
    expect(page.locator(".languages")).not_to_have_attribute("open", "")
    page.locator('header button[aria-label^="Theme"]').click()
    page.get_by_role("radio", name="Dark", exact=True).click()
    page.keyboard.press("Escape")
    expect(page.locator("html")).to_have_css("color-scheme", "dark")
    expect(preview.locator("html")).to_have_attribute("data-theme", "dark")
    expect(switch).not_to_be_checked()
    preview.locator('[data-mode="code"]').click()
    expect(preview.locator("#code-view")).to_contain_text("dracula.toggle")
    preview.locator('.toolbar [data-copy="snippet"]').click()
    expect(preview.locator("#notification")).not_to_be_empty()
    copied = page.evaluate("navigator.clipboard.readText()").replace("\r\n", "\n")
    assert copied == preview.locator("#code-view code").text_content()
    preview.locator('[data-mode="preview"]').click()
    expect(switch).not_to_be_checked()
    expect(page.locator("article table tbody tr")).to_have_count(6)
    preview.locator("#reset-preview").click()
    expect(switch).to_be_checked()

    page.emulate_media(reduced_motion="reduce")
    page.set_viewport_size({"width": 360, "height": 800})
    expect(current).to_be_hidden()
    menu = page.get_by_role("button", name="Open navigation", exact=True)
    menu.click()
    drawer = page.get_by_role("dialog", name="Dracula", exact=True)
    drawer.get_by_role("searchbox").fill("Switch")
    selected = drawer.locator('nav a[aria-current="page"]')
    expect(selected).to_have_text("Switch")
    expect(selected).to_be_in_viewport()
    page.keyboard.press("Escape")
    expect(drawer).to_be_hidden()
    expect(menu).to_be_focused()

    for lang, title, query in [("zh-Hant", "開關", "按鈕"), ("zh-Hans", "开关", "按钮")]:
        page.locator(".languages summary").click()
        page.locator(f'.languages a[hreflang="{lang}"]').click()
        expect(page.locator("h1")).to_have_text(title)
        expect(preview.locator("html")).to_have_attribute("lang", lang)
        expect(switch).to_be_visible()
        expect(page.locator("html")).to_have_css("color-scheme", "dark")
        assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
        search(page, query, query)
        expect(page.locator("iframe.preview")).to_have_attribute("src", re.compile("#button$"))
        page.go_back()
        expect(page.locator("h1")).to_have_text(title)

    page.set_viewport_size({"width": 1366, "height": 900})
    page.locator('.typeset a[href*="/gallery/"]').first.click()
    expect(page.locator('#access [role="switch"]')).to_be_visible()
    page.locator('.links [data-t="docs"]').click()
    expect(page).to_have_url(GUIDE + "zh-hans/components/switch/")
    expect(switch).to_be_visible()
    page.locator('[data-site-header] a[href="/dracula/"]').click()
    expect(page.locator("#navLinks")).to_be_visible()
    assert not errors, errors
    print("Passed navigation, search, Markdown, WASM, theme, mobile and languages")
    ctx.close()


if __name__ == "__main__":
    with sync_playwright() as pw:
        chrome = pw.chromium.launch(channel="chrome")
        run(chrome, "--live" in sys.argv)
        chrome.close()
