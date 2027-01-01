// In an x64 developer prompt, stage the verified SDK with a bridge build.
//   dracula new "%TEMP%\WebTest" --template bridge
//   dracula build --project "%TEMP%\WebTest"
//   set "SDK=%LOCALAPPDATA%\Dracula\sdk\webview2\1.0.4402.50\build\native"
//   clang -std=c11 -Wall -Wextra -Werror -I"%SDK%\include" tools/web_win_test.c -o "%TEMP%\WebTest\dist\web-test.exe" -lole32 -luser32 -lshell32 -luuid -lgdi32 -lcrypt32
//   "%TEMP%\WebTest\dist\web-test.exe"
// The host HWND stays hidden. The SDK loader must be adjacent to the executable.
#if !defined(_WIN32) || !__has_include(<WebView2.h>)
#error Include the WebView2 SDK headers in the x64 developer environment.
#endif
#ifdef NDEBUG
#error This test requires assertions.
#endif
#include "../pkg/dracula_web/web_win.c"
#include <assert.h>
#include <stdio.h>

static HWND window;
void *blood_win_hwnd_for_host(uint64_t host) { return host == 1 ? window : NULL; }
void blood_win_wake_ui(void) {}

static void pump(void) {
    MSG msg;
    while (PeekMessageW(&msg, NULL, 0, 0, PM_REMOVE)) {
        TranslateMessage(&msg);
        DispatchMessageW(&msg);
    }
    Sleep(5);
}

static uint32_t sync_view(BOOL app, uint32_t slot, const char *html) {
    return (app ? dracula_web_app_sync : dracula_web_sync)(
        1, slot, (const uint8_t *)html, strlen(html), 0, 0, 360, 200, 0, 0, 360, 200);
}

static uint64_t load(BOOL app, uint32_t slot, const char *html) {
    ULONGLONG deadline = GetTickCount64() + 15000;
    for (;;) {
        uint32_t status = sync_view(app, slot, html);
        assert(status != 0);
        if (status == 2) return find_panel(1, slot)->id;
        assert(GetTickCount64() < deadline);
        pump();
    }
}

static void wait_count(uint32_t slot, uint32_t count) {
    Panel *p = find_panel(1, slot);
    ULONGLONG deadline = GetTickCount64() + 5000;
    while (p->count < count) {
        assert(GetTickCount64() < deadline);
        pump();
    }
}

static void expect_text(uint32_t slot, const char *s) {
    uint8_t out[MESSAGE_LIMIT];
    size_t len = strlen(s);
    wait_count(slot, 1);
    assert(dracula_web_app_take(1, slot, NULL, 0) == len);
    assert(dracula_web_app_take(1, slot, out, len - 1) == len);
    assert(dracula_web_app_take(1, slot, out, sizeof(out)) == len);
    assert(!memcmp(out, s, len));
}

static void send_text(const char *s) {
    assert(dracula_web_app_send(1, 1, (const uint8_t *)s, strlen(s)) == 1);
}

static void check_preview(void) {
    Panel *preview = find_panel(1, 1);
    assert(preview && !preview->app && !preview->count);
    ICoreWebView2Settings *settings = NULL;
    assert(SUCCEEDED(ICoreWebView2_18_get_Settings(preview->view, &settings)));
    BOOL value;
    assert(SUCCEEDED(ICoreWebView2Settings_get_IsScriptEnabled(settings, &value)) && !value);
    assert(SUCCEEDED(ICoreWebView2Settings_get_IsWebMessageEnabled(settings, &value)) && !value);
    ICoreWebView2Settings_Release(settings);
    assert(!dracula_web_app_send(1, 1, (const uint8_t *)"x", 1));
    assert(!dracula_web_app_take(1, 1, NULL, 0));
}

int main(void) {
    assert(SUCCEEDED(CoInitializeEx(NULL, COINIT_APARTMENTTHREADED)));
    window = CreateWindowExW(0, L"STATIC", L"Dracula test", WS_OVERLAPPEDWINDOW,
        0, 0, 480, 240, NULL, NULL, GetModuleHandleW(NULL), NULL);
    assert(window);
    const char doc[] = "<!doctype html><meta charset=utf-8><script>"
        "const web = window.chrome.webview, send = s => web.postMessage(s);"
        "const frame = (kind,i) => JSON.stringify({v:1,kind,id:String(i).padStart(24,'0'),name:'load',payload:{}});"
        "web.addEventListener('message', e => {"
        " if(e.data==='burst') { for(let i=0;i<40;i++) send(String(i)) }"
        " else if(e.data==='cancelBurst') {"
        "  for(let i=0;i<32;i++) send(frame('open',i));"
        "  send(frame('ack',0));send(frame('cancel',0).replace(',\"id\"',' ,\"id\"'));"
        "  send(frame('cancel',0).padEnd(257));send(frame('cancel',0).padEnd(254)+'界');"
        "  for(let i=0;i<33;i++) send(frame('cancel',i).padEnd(i===0?256:0));"
        " } else send(e.data)"
        "});"
        "send({});send('');send('a\\x00b');send('界'.repeat(30000));send('ready');"
        "</script>";
    assert(sync_view(TRUE, 1, doc) == 1);
    assert(!dracula_web_app_send(1, 1, (const uint8_t *)"early", 5));
    uint64_t first = load(TRUE, 1, doc);
    expect_text(1, "ready");
    assert(load(TRUE, 1, doc) == first);
    assert(!dracula_web_app_send(1, 1, NULL, 1));
    assert(!dracula_web_app_send(1, 1, (const uint8_t *)"a\0b", 3));
    assert(!dracula_web_app_send(1, 1, (const uint8_t *)"\xff", 1));
    const char echo[] = "\uFEFF繁體中文 👋 \n '\" \\u0000 </script>";
    send_text(echo);
    expect_text(1, echo);
    char limit[65537];
    memset(limit, 'x', 65536);
    limit[65536] = 0;
    assert(!dracula_web_app_send(1, 1, (const uint8_t *)limit, sizeof(limit)));
    send_text(limit);
    expect_text(1, limit);

    send_text("burst");
    wait_count(1, 32);
    // Leave the inbox full while the remaining posts arrive.
    ULONGLONG settle = GetTickCount64() + 200;
    while (GetTickCount64() < settle) pump();
    for (int i = 0; i < 32; ++i) {
        char s[16];
        sprintf_s(s, sizeof(s), "%d", i);
        expect_text(1, s);
    }
    assert(!dracula_web_app_take(1, 1, NULL, 0));
    // The 32 opens plus 32 compact cancels fit in order across ring wrap.
    // Other frames, a noncanonical prefix, 257-byte frames and cancel 33 drop.
    send_text("cancelBurst");
    wait_count(1, 64);
    settle = GetTickCount64() + 200;
    while (GetTickCount64() < settle) pump();
    assert(find_panel(1, 1)->count == 64);
    for (int i = 0; i < 64; ++i) {
        char s[257];
        int n = sprintf_s(s, sizeof(s),
            "{\"v\":1,\"kind\":\"%s\",\"id\":\"%024d\",\"name\":\"load\",\"payload\":{}}",
            i < 32 ? "open" : "cancel", i % 32);
        assert(n > 0 && n < 256);
        if (i == 32) { memset(s + n, ' ', 256 - n); s[256] = 0; }
        expect_text(1, s);
    }
    assert(!dracula_web_app_take(1, 1, NULL, 0));
    assert(load(TRUE, 2, doc) != first);
    expect_text(2, "ready");
    send_text("discard on replacement");
    wait_count(1, 1);
    assert(!dracula_web_app_take(1, 2, NULL, 0));
    assert(load(TRUE, 1, "<script>chrome.webview.postMessage('new')</script>") != first);
    expect_text(1, "new");
    assert(load(TRUE, 1, doc) != first);
    wait_count(1, 1);
    uint64_t preview = load(FALSE, 1, doc);
    check_preview();
    assert(load(TRUE, 1, doc) != preview);
    expect_text(1, "ready");
    dracula_web_close(1, 1);
    dracula_web_close(1, 2);
    assert(!panels && !dracula_web_app_take(1, 1, NULL, 0));
    DestroyWindow(window);
    CoUninitialize();
    puts("WebView2 app messages, bounds, isolation and preview passed");
    return 0;
}
