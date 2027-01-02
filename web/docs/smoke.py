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


def check_installation(page):
    for os, marker in [("mac", "macos-arm64.tar.gz"), ("linux", "blood build dracula_cli.main"), ("windows", "windows-x64.zip")]:
        button = page.locator(f'[data-os="{os}"]')
        button.click()
        expect(button).to_have_attribute("aria-pressed", "true")
        download = page.locator("#downloadCode").inner_text()
        code = page.locator("#installCode").inner_text()
        assert "v0.7.0" in download and marker in download
        if os != "linux":
            assert ".sha256" in download and ("certutil" if os == "windows" else "shasum") in download
        assert "0.7.0" in code and "dracula --version" in code
        assert "install --prefix" in code and ".ps1" not in code and "pwsh" not in code
        for block, text in [("downloadCode", download), ("installCode", code)]:
            page.locator(f'[data-copy="{block}"]').click()
            page.wait_for_function("async text => await navigator.clipboard.readText() === text", arg=text)
    expect(page.locator("#review")).to_have_attribute("href", "guide/installation/")
    page.locator('[data-copy="skillCode"]').click()
    page.wait_for_function("async () => (await navigator.clipboard.readText()).includes('dracula skills install')")
    page.set_viewport_size({"width": 360, "height": 800})
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    page.set_viewport_size({"width": 1366, "height": 900})
    page.goto(SITE + "gallery/#checkbox")
    expect(page.locator("#commands")).to_contain_text("dracula new")
    expect(page.locator("#install-note")).to_be_hidden()
    expect(page.locator("#setup")).to_have_attribute("href", "../guide/installation/")
    page.goto(SITE + "gallery/#approval-card")
    expect(page.locator("#install-note")).to_be_visible()
    expect(page.locator("#commands")).to_contain_text("dracula run --example daybook")
    expect(page.locator("#desktop-example")).to_have_attribute("href", re.compile(r"/examples/daybook$"))
    expect(page.get_by_role("button", name="Allow once", exact=True)).to_be_visible()
    page.goto(GUIDE + "zh-hant/components/calendar/")
    expect(page.locator("h1")).to_have_text("月曆")
    expect(page.frame_locator("iframe.preview").get_by_role("button", name="下個月")).to_be_visible()
    page.goto(SITE)


def check_services(page):
    for prefix in ("", "zh-hant/", "zh-hans/"):
        page.goto(GUIDE + prefix)
        page.locator("html[data-ashlar-hydrated]").wait_for()
        page.locator('.typeset a[href$="/desktop-services"]').first.click()
        for command in ("dracula add activation", "dracula add net", "dracula add system", "--file-ext"):
            expect(page.locator("article")).to_contain_text(command)


def check_daybook(page):
    for lang, prefix in [("en", ""), ("zh-Hant", "zh-hant/"), ("zh-Hans", "zh-hans/")]:
        for source in ("", "showcase/"):
            page.goto(GUIDE + prefix + source)
            page.locator("html[data-ashlar-hydrated]").wait_for()
            page.locator('.typeset a[href$="/daybook"]').first.click()
            expect(page.locator("h1")).to_contain_text("Daybook")
            expect(page.locator("html")).to_have_attribute("lang", lang)
        article = page.locator("article")
        expect(article).to_contain_text("blood run daybook.main")
        expect(article).to_contain_text("dracula.winui_slot")
        expect(article).to_contain_text("bar.sync_window")
        for name in ("winui-menu", "mac-popover"):
            image = article.locator(f'img[src$="daybook-{name}.png"]')
            image.scroll_into_view_if_needed()
            expect(image).to_have_attribute("alt", re.compile(".+"))
            image.evaluate("img => img.decode()")
            assert image.evaluate("img => img.naturalWidth >= 1000")
        for width in (320, 1366):
            page.set_viewport_size({"width": width, "height": 800})
            assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")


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
    check_installation(page)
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
    drawer = page.get_by_role("dialog", name="Dracula", exact=True)
    # Reopen with focus back on the trigger. A tooltip must not steal Escape.
    for _ in range(2):
        menu.click()
        expect(drawer.get_by_role("link", name="Showcase", exact=True)).to_be_visible()
        box = drawer.get_by_role("searchbox")
        box.click()
        box.fill("Switch")
        selected = drawer.locator('nav a[aria-current="page"]')
        expect(selected).to_have_text("Switch")
        expect(selected).to_be_in_viewport()
        expect(drawer.locator("nav a:visible")).to_have_count(1)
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
    expect(page.locator('.links [data-t="showcase"]')).to_have_attribute("href", "../guide/zh-hans/showcase/")
    page.locator('.links [data-t="docs"]').click()
    expect(page).to_have_url(GUIDE + "zh-hans/components/switch/")
    expect(switch).to_be_visible()
    expect(page.locator('[data-site-header] nav a[href*="/gallery/"]')).to_have_attribute(
        "href", "/dracula/gallery/?lang=zh-Hans#switch")
    page.locator('[data-site-header] a[href="/dracula/"]').click()
    expect(page.locator("#navLinks")).to_be_visible()
    page.locator('.app-grid a[href$="#ashlardisplay"]').click()
    page.locator("html[data-ashlar-hydrated]").wait_for()
    expect(page.locator("#ashlardisplay")).to_be_in_viewport()
    for lang in ("zh-Hant", "zh-Hans", "en"):
        page.locator(".languages summary").click()
        page.locator(f'.languages a[hreflang="{lang}"]').click()
        expect(page.locator("html")).to_have_attribute("lang", lang)
        page.locator("html[data-ashlar-hydrated]").wait_for()
        expect(page).to_have_url(re.compile(r"/showcase/#ashlardisplay$"))
        expect(page.locator("#ashlardisplay")).to_be_in_viewport()
        expect(page.locator("article img")).to_have_count(2)
        page.wait_for_function("Array.from(document.querySelectorAll('article img')).every(i => i.naturalWidth > 0)")
    # A same-document return to #mimotrip can leave the menu open. Check both
    # opening and closing it after scrolling independently of the URL fragment.
    language = page.locator(".languages summary")
    traditional = page.locator('.languages a[hreflang="zh-Hant"]')
    for width in (320, 360, 414, 1366):
        page.set_viewport_size({"width": width, "height": 800})
        page.goto(GUIDE + "showcase/#mimotrip")
        page.locator("html[data-ashlar-hydrated]").wait_for()
        expect(page.locator("#mimotrip")).to_be_in_viewport()
        assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
        page.locator("#ashlardisplay").evaluate("el => el.scrollIntoView()")
        language.click()
        expect(traditional).to_have_attribute("href", "/dracula/guide/zh-hant/showcase/#ashlardisplay")
    if not traditional.is_visible():
        language.click()
    traditional.click()
    expect(page).to_have_url(GUIDE + "zh-hant/showcase/#ashlardisplay")
    expect(page.locator("#ashlardisplay")).to_be_in_viewport()
    check_services(page)
    check_daybook(page)
    assert not errors, errors
    print("Passed navigation, search, Markdown, WASM, theme, mobile, languages, showcase, desktop services and Daybook")
    ctx.close()


if __name__ == "__main__":
    with sync_playwright() as pw:
        chrome = pw.chromium.launch(channel="chrome")
        run(chrome, "--live" in sys.argv)
        chrome.close()
