"""Run locally with python web/replies_test.py or pass a deployed site root."""
from functools import partial
from http.server import ThreadingHTTPServer
import json
from pathlib import Path
import sys
from threading import Event, Thread

from playwright.sync_api import expect, sync_playwright
from gallery.focus_test import Docs


class StreamDocs(Docs):
    """Delay the terminal SSE event until Chrome has rendered the first chunk."""

    send_terminal = Event()

    def do_GET(self):
        if self.path != "/events":
            return super().do_GET()
        self.send_response(200)
        self.send_header("Content-Type", "text/event-stream; charset=utf-8")
        self.end_headers()
        text = 'Streaming 👋\n```openui\nroot = Button("Next", @ToAssistant("go"))\n```\n'
        event = {"type": "response.output_text.delta", "delta": text}
        self.wfile.write(("data: " + json.dumps(event, ensure_ascii=False) + "\r\n\r\n").encode())
        self.wfile.flush()
        if self.send_terminal.wait(15):
            self.wfile.write(b'data: {"type":"response.completed","response":{"status":"completed"}}\n\n')


def check_fetch(page):
    StreamDocs.send_terminal.clear()
    page.evaluate("""async () => {
        const {renderBlocks} = await import('./thread.js')
        const bytes = await (await fetch('replies.wasm')).arrayBuffer()
        const host = document.createElement('div')
        host.id = 'network'
        host.className = 'message'
        document.querySelector('.thread').append(host)
        const signal = new AbortController().signal
        const response = await fetch('/events', {signal})
        window.streamDone = renderBlocks(host, response, {
            bytes, signal, lang:'en', dark:false, title:'Test',
            onAction: event => host.dataset.action = event.payload
        })
    }""")
    host = page.locator("#network")
    try:
        expect(host.locator(".text").first).to_have_text("Streaming 👋")
        expect(page.frame_locator("#network iframe").locator("#access button")).to_be_visible()
        expect(host).to_have_js_property("inert", True)
        press_card(page, "#network iframe")
        assert host.get_attribute("data-action") is None
    finally:
        StreamDocs.send_terminal.set()
    page.evaluate("window.streamDone")
    expect(host).to_have_js_property("inert", False)
    press_card(page, "#network iframe")
    expect(host).to_have_attribute("data-action", "go")
    host.evaluate("el => el.remove()")


def press_card(page, selector):
    button = page.frame_locator(selector).locator("#access button")
    expect(button).to_be_visible()
    button.scroll_into_view_if_needed()
    box = button.bounding_box()
    page.mouse.click(box["x"] + box["width"] / 2, box["y"] + box["height"] / 2)


def observe_fold(page, selector):
    # Listen before the action so a slow polling interval can't miss the exit.
    page.locator(selector).evaluate("""el => {
        window.folded = false
        el.addEventListener('animationstart', event => {
            if (event.target !== el || event.animationName !== 'reply-out') return
            const effects = el.getAnimations().map(a => a.animationName)
            window.folded = el.inert && effects.includes('reply-fold')
        })
    }""")


def check_incremental(page):
    # Resume the generator after each update, independent of CPU / network speed.
    state = page.evaluate(r"""async () => {
        const {renderBlocks} = await import('./thread.js')
        const bytes = await (await fetch('replies.wasm')).arrayBuffer()
        const message = document.createElement('div')
        message.className = 'message'
        document.querySelector('#conversation').append(message)
        const {signal} = new AbortController()
        const encode = s => new TextEncoder().encode(s)
        const result = {}
        async function* data() {
            yield encode('第一')
            const head = message.querySelector('.text').firstChild
            result.animating = message.getAnimations({subtree:true}).some(a => a.animationName === 'ink')
            yield encode('段 👋\n```html\n<ul><li>private')
            const slot = message.querySelector('.html.pending')
            result.hidden = !!slot && !message.querySelector('iframe') && !message.textContent.includes('private')
            yield encode('</li></ul>\n```\n第二段\n```openui\n')
            const visual = slot.querySelector('iframe')
            result.stable = !!visual && head === message.querySelector('.text').firstChild
            result.pending = !!message.querySelector('.openui.pending')
            yield encode('root = Button("Next", @ToAssistant("go"))\n```\n')
            result.locked = message.inert && !!message.querySelector('.native-card')
            yield encode('完成')
            result.once = visual === message.querySelector('.html iframe')
        }
        try {
            await renderBlocks(message, data(), {bytes, signal, lang:'zh-Hant', title:'Sample', onAction() {}})
            result.done = !message.inert && !message.hasAttribute('aria-busy') && !message.querySelector('.pending')
            result.text = Array.from(message.querySelectorAll('.text'), node => node.textContent)
            return result
        } finally {
            message.remove()
        }
    }""")
    assert state.pop("text") == ["第一段 👋", "第二段", "完成"], state
    assert all(state.values()), state


def check_mixed(page, lang):
    initial = "#conversation > .message:first-child iframe.native-card"
    following = "#conversation .follow iframe.native-card"
    preview = page.locator("#conversation .html iframe")
    expect(preview).to_have_attribute("sandbox", "")
    expect(page.frame_locator(initial).locator("#access button")).to_be_visible()
    expect(page.locator(initial)).to_have_css("height", "44px")
    press_card(page, initial)
    expect(page.frame_locator(following).locator("#example-output")).to_contain_text("20%")
    observe_fold(page, ".follow")
    press_card(page, following)
    expect(page.locator(".follow")).to_have_count(0)
    assert page.evaluate("window.folded")
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    if lang == "en":
        # Follow a long response, then leave the reader at their chosen line.
        prose = "\n".join(f"Item {i} 👋" for i in range(300))
        page.locator("#source").fill(prose)
        page.locator("#stream").click()
        page.wait_for_function("document.querySelector('#conversation').scrollTop > 250")
        thread = page.locator("#conversation")
        thread.evaluate("el => el.scrollTop = 60")
        expect(page.locator("#reading")).to_be_hidden(timeout=9000)
        expect(thread.locator(".text span")).to_have_count(0)
        assert abs(thread.evaluate("el => el.scrollTop") - 60) < 2
        assert thread.locator(".text").text_content() == prose
    if lang != "zh-Hant":
        return
    # Incomplete and cancelled messages cannot leave any live actions behind.
    editor = page.locator("#source")
    draft = editor.input_value()
    check_incremental(page)
    page.locator("#stream").click()
    expect(page.locator("#reading")).to_be_visible()
    expect(page.locator("#conversation .text").first).to_be_visible()
    expect(page.locator(initial)).to_have_count(0)
    expect(page.locator(".html.pending")).to_be_visible()
    expect(page.locator("#conversation iframe")).to_have_count(0)
    meter = page.get_by_role("progressbar")
    expect(meter).to_have_css("height", "6px")
    assert meter.evaluate("""el => Number(el.ariaValueNow) > 0 &&
        el.ariaValueNow + '%' === document.querySelector('#percentage').textContent""")
    page.emulate_media(reduced_motion="reduce")
    assert page.locator(".html.pending").evaluate(
        "el => ['::before','::after'].every(p => getComputedStyle(el, p).animationName === 'none')"
    )
    observe_fold(page, "#conversation")
    page.locator("#stream").click()
    expect(page.locator("#conversation .message")).to_have_count(0)
    assert not page.evaluate("window.folded")
    page.emulate_media(reduced_motion="no-preference")
    expect(page.locator("#reading")).to_be_hidden()
    expect(editor).to_have_value(draft)
    expect(page.locator("#conversation iframe")).to_have_count(0)
    expect(page.locator(".pending")).to_have_count(0)
    page.locator("#stream").click()
    expect(page.locator("#reading")).to_be_hidden(timeout=9000)
    expect(page.frame_locator(initial).locator("#access button")).to_be_visible()
    expect(page.locator("#conversation .text span")).to_have_count(0)
    expect(page.locator("#conversation .text").first).to_have_text(draft.splitlines()[0])
    page.emulate_media(reduced_motion="reduce")
    page.locator("#apply").click()
    expect(page.frame_locator(initial).locator("#access button")).to_be_visible()
    expect(page.locator("#conversation .text span")).to_have_count(0)
    bars = page.frame_locator("#conversation .html iframe").locator('i b')
    expect(bars.first).to_have_css("animation-name", "none")
    expect(bars.first).to_have_css("clip-path", "none")
    page.emulate_media(reduced_motion="no-preference")
    editor.fill(draft + "\n```chatkit\n{")
    page.locator("#apply").click()
    expect(page.locator("#error")).to_be_visible()
    expect(page.locator("#conversation iframe")).to_have_count(0)
    editor.fill("文字 <em>plain</em>\n```openui\nroot = Button(\"檢視\", @ToAssistant(\"測試\"))\n```")
    page.locator("#apply").click()
    expect(page.locator("#conversation .text")).to_have_text("文字 <em>plain</em>")
    press_card(page, initial)
    expect(page.locator(".follow pre")).to_contain_text('"payload": "測試"')


def check_events(page, lang):
    page.locator("[data-mode=sse]").click()
    editor = page.locator("#source")
    expect(page.locator("#conversation .html iframe")).to_have_attribute("sandbox", "")
    expect(page.frame_locator("#conversation .native-card").locator("#access button")).to_be_visible()
    sample = editor.input_value()
    assert "response.output_text.delta" in sample
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    if lang != "en":
        return
    # Pasted text can omit the trailing blank delimiter. A terminal event
    # itself must still exist, otherwise all previews are discarded.
    incomplete = sample.rsplit("data:", 1)[0]
    editor.fill(incomplete)
    page.locator("#apply").click()
    expect(page.locator("#error")).to_be_visible()
    expect(page.locator("#conversation iframe")).to_have_count(0)
    chat = (
        'data: {"choices":[{"index":0,"delta":{"content":"完成 🦇"}}]}\r\n\r\n'
        'data: {"choices":[{"index":0,"delta":{},"finish_reason":"stop"}]}\r\n\r\n'
        'data: [DONE]'
    )
    page.locator("#recording").set_input_files({
        "name": "events.sse", "mimeType": "text/event-stream", "buffer": chat.encode()
    })
    expect(page.locator("#reading")).to_be_visible()
    expect(page.locator("#reading")).to_be_hidden(timeout=9000)
    expect(page.locator("#conversation .text")).to_have_text("完成 🦇")
    expect(page.locator("#error")).to_be_hidden()
    page.locator("#reset").click()
    expect(editor).to_have_value(sample)


def check(page, url, lang, local_fixture):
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
    expect(frame.locator("li").first).to_have_css("animation-name", "dracula-reply-enter")
    expect(frame.locator("i b").last).to_have_css("animation-name", "dracula-reply-fill")
    assert frame.locator("i b").evaluate_all(
        "els => new Set(els.map(el => getComputedStyle(el).animationDelay)).size"
    ) == 5
    expect(page.locator("#visual iframe")).to_have_attribute("sandbox", "")
    expect(frame.locator("i b").first).to_have_css("background-color", "oklch(0.6 0.1062 184.7)")
    details = frame.locator("details")
    summary = frame.locator("summary")
    summary.click()
    expect(details).to_have_attribute("open", "")
    expect(details).to_have_js_property("open", True)
    page.wait_for_timeout(270)
    opened = details.bounding_box()["height"]
    summary.press("Enter")
    expect(details).to_have_js_property("open", False)
    if lang == "en":
        # The native open flag clears immediately. The content stays painted
        # while closing, then lets the following layout move up.
        sample = details.evaluate("""el => {
            const style = getComputedStyle(el, '::details-content')
            return [style.contentVisibility, parseFloat(style.transitionDuration)]
        }""")
        assert sample[0] == "visible" and sample[1] > 0, sample
    page.wait_for_timeout(270)
    assert details.bounding_box()["height"] < opened
    page.locator("#theme").click()
    expect(frame.locator("i b").first).to_have_css("background-color", "oklch(0.696 0.1518 162.48)")
    source = page.locator("#source")
    source.fill('<progress value="3" max="4"></progress><progress></progress>')
    page.locator("#apply").click()
    bars = frame.locator("progress")
    expect(bars).to_have_count(2)
    expect(bars.first).to_have_css("height", "8px")
    expect(bars.first).to_have_js_property("position", 0.75)
    expect(bars.last).to_have_css("animation-name", "dracula-pending")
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
    check_events(page, lang)
    if local_fixture and lang == "en":
        check_fetch(page)
    assert page.evaluate("document.documentElement.scrollWidth <= innerWidth")
    assert not requests, requests
    assert not errors, errors


def run(url, local_fixture=False):
    with sync_playwright() as pw:
        browser = pw.chromium.launch(channel="chrome")
        for lang, width in (("en", 1360), ("zh-Hant", 390), ("zh-Hans", 320)):
            page = browser.new_page(viewport={"width": width, "height": 1080}, color_scheme="light")
            check(page, url, lang, local_fixture)
            page.close()
            print(lang, width, "passed")
        browser.close()


if __name__ == "__main__":
    if len(sys.argv) > 1:
        run(sys.argv[1].rstrip("/") + "/")
    else:
        docs = Path(__file__).resolve().parents[1] / "docs"
        with ThreadingHTTPServer(("127.0.0.1", 0), partial(StreamDocs, directory=docs)) as server:
            Thread(target=server.serve_forever, daemon=True).start()
            try:
                run(f"http://127.0.0.1:{server.server_port}/", local_fixture=True)
            finally:
                server.shutdown()
