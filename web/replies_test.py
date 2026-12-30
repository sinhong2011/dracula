"""Run locally with python web/replies_test.py or pass a deployed site root."""
from functools import partial
from http.server import ThreadingHTTPServer
from pathlib import Path
import sys
from threading import Thread

from playwright.sync_api import expect, sync_playwright
from gallery.focus_test import Docs


def press_card(page, selector):
    button = page.frame_locator(selector).locator("#access button")
    expect(button).to_be_visible()
    button.scroll_into_view_if_needed()
    box = button.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def check_mixed(page, lang):
    initial = "#conversation > .message:first-child iframe.native-card"
    following = "#conversation .follow iframe.native-card"
    preview = page.locator("#conversation .html iframe")
    expect(preview).to_have_attribute("sandbox", "")
    expect(page.frame_locator(initial).locator("#access button")).to_be_visible()
    expect(page.locator(initial)).to_have_css("height", "44px")
    press_card(page, initial)
    expect(page.frame_locator(following).locator("#example-output")).to_contain_text("20%")
    press_card(page, following)
    expect(page.locator(".follow")).to_have_count(0)
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    if lang != "zh-Hant":
        return
    # Incomplete and cancelled messages cannot leave any live actions behind.
    editor = page.locator("#source")
    draft = editor.input_value()
    page.locator("#stream").click()
    expect(page.locator("#reading")).to_be_visible()
    expect(page.locator("#conversation .text").first).to_be_visible()
    expect(page.locator(initial)).to_have_count(0)
    page.locator("#stream").click()
    expect(page.locator("#reading")).to_be_hidden()
    expect(editor).to_have_value(draft)
    expect(page.locator("#conversation iframe")).to_have_count(0)
    page.locator("#stream").click()
    expect(page.locator("#reading")).to_be_hidden(timeout=9000)
    expect(page.frame_locator(initial).locator("#access button")).to_be_visible()
    editor.fill(draft + "\n```chatkit\n{")
    page.locator("#apply").click()
    expect(page.locator("#error")).to_be_visible()
    expect(page.locator("#conversation iframe")).to_have_count(0)
    editor.fill("文字 <em>plain</em>\n```openui\nroot = Button(\"檢視\", @ToAssistant(\"測試\"))\n```")
    page.locator("#apply").click()
    expect(page.locator("#conversation .text")).to_have_text("文字 <em>plain</em>")
    press_card(page, initial)
    expect(page.locator(".follow pre")).to_contain_text('"payload": "測試"')


def check(page, url, lang):
    errors, requests = [], []
    page.on("pageerror", lambda error: errors.append(str(error)))
    # Chromium can emit a request event for a CSS URL rejected by CSP.
    # Requests reaching the network interceptor are actual policy failures.
    def intercept(route):
        requests.append(route.request.url)
        route.abort()

    page.route("**://blocked.invalid/**", intercept)
    page.goto(url + "replies/?lang=" + lang)
    check_mixed(page, lang)
    page.locator("[data-mode=html]").click()
    frame = page.frame_locator("#visual iframe")
    expect(frame.locator("li")).to_have_count(5)
    expect(page.locator("#visual iframe")).to_have_attribute("sandbox", "")
    expect(frame.locator("i b").first).to_have_css("background-color", "oklch(0.6 0.1062 184.7)")
    frame.locator("summary").click()
    expect(frame.locator("details")).to_have_attribute("open", "")
    page.locator("#theme").click()
    expect(frame.locator("i b").first).to_have_css("background-color", "oklch(0.696 0.1518 162.48)")
    source = page.locator("#source")
    source.fill("""<meta http-equiv="refresh" content="0;url=https://blocked.invalid/">
        <script>document.body.textContent = 'executed'</script>
        <iframe src="https://blocked.invalid/frame"></iframe>
        <style>body { background-image:url(https://blocked.invalid/style) }</style>
        <img src="https://blocked.invalid/image" onerror="alert(1)">
        <p>Local only</p>""")
    page.locator("#apply").click()
    expect(frame.locator("p")).to_have_text("Local only")
    expect(frame.locator("script, iframe, img[src], [onerror], meta[http-equiv=refresh]")).to_have_count(0)
    assert not requests, requests
    for mode, response in (("openui", "ToAssistant"), ("chatkit", "tasks.compare")):
        page.locator(f"[data-mode={mode}]").click()
        button = page.locator("#access button")
        expect(button).to_be_visible()
        button.scroll_into_view_if_needed()
        box = button.bounding_box()
        if lang != "en":
            assert box["width"] >= 84, box
        page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)
        expect(page.locator("#example-output")).to_contain_text(response)
        source.fill("not a valid component")
        source.press("Control+Enter")
        expect(page.locator("#error")).to_be_visible()
        expect(button).not_to_be_visible()
        page.locator("#reset").click()
        expect(button).to_be_visible()
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    assert not requests, requests
    assert not errors, errors


def run(url):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome")
        for lang, width in (("en", 1360), ("zh-Hant", 390), ("zh-Hans", 320)):
            page = browser.new_page(viewport={"width": width, "height": 1080}, color_scheme="light")
            check(page, url, lang)
            page.close()
            print(lang, width, "passed")
        browser.close()


if __name__ == "__main__":
    if len(sys.argv) > 1:
        run(sys.argv[1].rstrip("/") + "/")
    else:
        docs = Path(__file__).resolve().parents[1] / "docs"
        with ThreadingHTTPServer(("127.0.0.1", 0), partial(Docs, directory=docs)) as server:
            Thread(target=server.serve_forever, daemon=True).start()
            try:
                run(f"http://127.0.0.1:{server.server_port}/")
            finally:
                server.shutdown()
