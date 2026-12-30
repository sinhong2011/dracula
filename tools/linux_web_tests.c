// Real GTK and WebKit, with only the Blood pixel source and event queue
// substituted. linux_web_window_test.py exercises both packaged runners.
#include "../pkg/dracula_web/web_linux.c"
#include <arpa/inet.h>
#include <poll.h>
#include <stdio.h>
#include <sys/socket.h>
#include <unistd.h>

#define CHECK(x) do { if (!(x)) { fprintf(stderr, "check failed at %d: %s\n", __LINE__, #x); return 1; } } while (0)
enum { HOST = 11, APP = 42, AI = 7, WIDTH = 380, HEIGHT = 280 };
static int readbacks;
static int quota = -1, received;
static DInput posted[DW_INPUT_LIMIT + 1];

uint64_t blood_ui_post_event(uint64_t host, uint64_t kind, uint64_t mods, int64_t a, int64_t b) {
    if (quota == 0) return 0;
    if (quota > 0) {
        --quota;
        if (received < DW_INPUT_LIMIT + 1) posted[received++] = (DInput){ kind, mods, a, b };
    }
    return host == HOST;
}

void blood_ui_set_logical_size(uint64_t host, uint32_t w, uint32_t h) {
    (void)host; (void)w; (void)h;
}

uint64_t blood_ui_read_pixels(uint64_t host, uint8_t *dst, uint64_t cap) {
    if (host != HOST) return 0;
    if (!dst) return ((uint64_t)WIDTH << 32) | HEIGHT;
    if (cap != 4 * WIDTH * HEIGHT) return 0;
    ++readbacks;
    memset(dst, 0xff, cap);
    return cap;
}

static void pump(unsigned ms) {
    gint64 end = g_get_monotonic_time() + ms * 1000;
    while (g_get_monotonic_time() < end) {
        for (int i = 0; i < 32 && g_main_context_iteration(NULL, FALSE); ++i) {}
        g_usleep(2000);
    }
}

static int show(uint32_t slot, int app, const char *html) {
    float y = slot == AI ? 142 : 6;
    return place(HOST, slot, app, (const uint8_t *)html, strlen(html), 4, y, 372, 132, 4, y, 372, 132);
}

static DPane *loaded(uint32_t slot, int app, const char *html) {
    int state = show(slot, app, html);
    if (state != 1) return NULL;
    for (int i = 0; state == 1 && i < 1500; ++i) {
        pump(10);
        state = show(slot, app, html);
    }
    pump(100);
    return state == 2 ? pane_at(lookup(HOST), slot) : NULL;
}

static int consume(uint32_t slot, const char *expected) {
    uint8_t buf[64];
    for (int i = 0; i < 300 && !dracula_web_app_take(HOST, slot, NULL, 0); ++i) pump(10);
    size_t n = dracula_web_app_take(HOST, slot, NULL, 0);
    return n > 1 && n == strlen(expected) && !dracula_web_app_take(HOST, slot, buf, n - 1) &&
        dracula_web_app_take(HOST, slot, buf, sizeof buf) == n && !memcmp(buf, expected, n);
}

static int pressure(void) {
    DWindow d = { .host = HOST, .scale = 2, .w = 300, .h = 160, .min_w = 100, .min_h = 100 };
    quota = 0;
    dw_commit(NULL, "中文字🎉", &d);
    CHECK(dw_post(&d, DW_UP, 0, 16, 32));
    for (int i = 0; i < 5; ++i) {
        quota = 1;
        dw_drain(&d);
        CHECK(received == i + 1);
    }
    CHECK(posted[0].kind == DW_TEXT && posted[0].b == 0x4e2d && posted[1].b == 0x6587);
    CHECK(posted[2].b == 0x5b57 && posted[3].b == 0x1f389 && posted[4].kind == DW_UP);
    received = 0;
    char *full = g_strnfill(DW_INPUT_LIMIT, 'a');
    dw_commit(NULL, full, &d);
    g_free(full);
    CHECK(d.pending.length == DW_INPUT_LIMIT && dw_post(&d, DW_UP, 0, 0, 0));
    quota = DW_INPUT_LIMIT + 1;
    dw_drain(&d);
    CHECK(!d.pending.length && received == DW_INPUT_LIMIT + 1 && posted[DW_INPUT_LIMIT].kind == DW_UP);
    dw_request_size(&d, 3000, 1600);
    CHECK(d.w == 300 && d.h == 160);
    quota = -1;
    dw_request_size(&d, 3000, 1600);
    CHECK(d.w == 2621 && d.h == 1600 && 4 * d.w * d.h <= DW_MAX_PIXELS);
    dw_request_size(&d, 300, 160);
    CHECK(d.w == 300 && d.h == 160);
    return 0;
}

int main(void) {
    CHECK(!pressure());
    CHECK(dracula_web_desktop_scale() > 0);
    CHECK(dracula_web_desktop_present(HOST, (const uint8_t *)"Test", 4, WIDTH, HEIGHT, 0, 0, 1, 0, 0) == 1);
    DWindow *window = lookup(HOST)->shell;
    CHECK(!gtk_widget_get_visible(GTK_WIDGET(window->window)) &&
          !gtk_widget_get_realized(GTK_WIDGET(window->window)) && !readbacks);
    CHECK(!dracula_web_app_sync(77, APP, (const uint8_t *)"x", 1, 0, 0, 20, 20, 0, 0, 20, 20));
    CHECK(!dracula_web_desktop_present(77, (const uint8_t *)"Test", 4, WIDTH, HEIGHT, 0, 0, 1, 0, 1));
    const char *title = "書桌";
    CHECK(dracula_web_desktop_present(HOST, (const uint8_t *)title, strlen(title),
          WIDTH, HEIGHT, 320.25f, 300, 1, 0, 1) == 1);
    CHECK(gtk_widget_get_visible(GTK_WIDGET(window->window)) && !strcmp(gtk_window_get_title(window->window), title));
    // Raised and lowered runtime minima apply to GTK and the backing resize.
    int mw, mh;
    gtk_widget_get_size_request(window->overlay, &mw, &mh);
    CHECK(mw == 321 && mh == HEIGHT);
    dw_request_size(window, 150, 120);
    CHECK(window->w == mw && window->h == mh);
    CHECK(!dracula_web_desktop_present(HOST, (const uint8_t *)title, strlen(title),
          8192, 8192, 8192, 8192, 1, 0, 1));
    CHECK(window->min_w == mw && window->min_h == mh);
    CHECK(dracula_web_desktop_present(HOST, (const uint8_t *)title, strlen(title),
          WIDTH, HEIGHT, 100, 80, 1, 0, 1) == 1);
    gtk_widget_get_size_request(window->overlay, &mw, &mh);
    CHECK(mw == 100 && mh == 80);
    dw_request_size(window, 150, 120);
    CHECK(window->w == 150 && window->h == 120);
    dw_request_size(window, WIDTH, HEIGHT);
    CHECK(readbacks == 1);

    // No CSP in the fixture. The native policies alone must stop this
    // script, image request and redirect. The listener is loopback only.
    int fd = socket(AF_INET, SOCK_STREAM | SOCK_CLOEXEC, 0);
    struct sockaddr_in addr = { .sin_family = AF_INET, .sin_addr.s_addr = htonl(INADDR_LOOPBACK) };
    socklen_t addr_size = sizeof addr;
    CHECK(fd >= 0 && !bind(fd, (struct sockaddr *)&addr, addr_size) &&
          !listen(fd, 8) && !getsockname(fd, (struct sockaddr *)&addr, &addr_size));
    unsigned port = ntohs(addr.sin_port);
    char *html = g_strdup_printf("<title>Isolated</title><script>document.title='script ran'</script>"
        "<img src='http://127.0.0.1:%u/image'><meta http-equiv=refresh content='0;url=http://127.0.0.1:%u/nav'>",
        port, port);
    DPane *preview = loaded(AI, FALSE, html);
    CHECK(preview && !preview->trusted);
    CHECK(!webkit_settings_get_enable_javascript(webkit_web_view_get_settings(preview->web)));
    CHECK(!g_strcmp0(webkit_web_view_get_title(preview->web), "Isolated"));
    CHECK(webkit_network_session_is_ephemeral(webkit_web_view_get_network_session(preview->web)));
    CHECK(!dracula_web_app_send(HOST, AI, (const uint8_t *)"x", 1));
    CHECK(!dracula_web_app_take(HOST, AI, NULL, 0));

    const char *trusted = "<meta charset=utf-8><script>const h=webkit.messageHandlers.dracula;"
        "window.__draculaReceive = m=>h.postMessage(m);h.postMessage('你好');"
        "h.postMessage(7);h.postMessage('bad\\0payload');h.postMessage('x'.repeat(65537))</script>";
    DPane *app = loaded(APP, TRUE, trusted);
    CHECK(app && app->trusted && consume(APP, "你好"));
    // Hiding keeps the same host and WebKit instances. Read back a newer
    // hidden frame once when the window is shown again.
    CHECK(dracula_web_desktop_present(HOST, (const uint8_t *)title, strlen(title),
          WIDTH, HEIGHT, 100, 80, 2, 0, 0) == 1);
    CHECK(!gtk_widget_get_visible(GTK_WIDGET(window->window)) && !window->closed && readbacks == 1);
    CHECK(dracula_web_desktop_present(HOST, (const uint8_t *)title, strlen(title),
          WIDTH, HEIGHT, 100, 80, 2, 0, 1) == 1);
    CHECK(gtk_widget_get_visible(GTK_WIDGET(window->window)) && readbacks == 2);
    CHECK(pane_at(lookup(HOST), APP) == app && pane_at(lookup(HOST), AI) == preview);
    CHECK(!dracula_web_app_take(HOST, APP, NULL, 0));
    CHECK(!dracula_web_app_take(HOST + 1, APP, NULL, 0));
    const char payload[] = "quote '\" \\ \n 繁體";
    CHECK(dracula_web_app_send(HOST, APP, (const uint8_t *)payload, strlen(payload)));
    CHECK(consume(APP, payload));
    CHECK(!dracula_web_app_send(HOST, APP, (const uint8_t *)"a\0b", 3));

    // The child stays 372 x 132 while scrolling past the visible rectangle.
    CHECK(dracula_web_app_sync(HOST, APP, (const uint8_t *)trusted, strlen(trusted),
          4, -28, 372, 132, 10, 5, 343, 95) == 2);
    pump(150);
    CHECK(gtk_widget_get_width(GTK_WIDGET(app->clip)) == 343);
    CHECK(gtk_widget_get_height(GTK_WIDGET(app->clip)) == 95);
    CHECK(gtk_widget_get_width(GTK_WIDGET(app->web)) == 372);
    CHECK(gtk_widget_get_height(GTK_WIDGET(app->web)) == 132);
    CHECK(dracula_web_app_sync(HOST, APP, NULL, 0, 0, 0, 0, 0, 0, 0, 0, 0) == 2);
    CHECK(!gtk_widget_get_visible(GTK_WIDGET(app->clip)));
    CHECK(show(APP, TRUE, trusted) == 2 && pane_at(lookup(HOST), APP) == app);
    CHECK(gtk_widget_get_visible(GTK_WIDGET(app->clip)));
    CHECK(!g_strcmp0(webkit_web_view_get_uri(preview->web), "about:blank"));
    struct pollfd probe = { .fd = fd, .events = POLLIN };
    CHECK(poll(&probe, 1, 0) == 0);
    close(fd);
    g_free(html);

    const char *burst = "<script>const h=webkit.messageHandlers.dracula;"
        "for(let i=0;i<33;i++) h.postMessage('call'+i);"
        "for(let i=0;i<33;i++) h.postMessage('{\"v\":1,\"kind\":\"cancel\",'+i+'}')</script>";
    DPane *next = loaded(APP, TRUE, burst);
    CHECK(next && next->inbox.length == 64);
    for (int i = 0; i < 32; ++i) {
        char name[16];
        snprintf(name, sizeof name, "call%d", i);
        CHECK(consume(APP, name));
    }
    CHECK(consume(APP, "{\"v\":1,\"kind\":\"cancel\",0}"));
    // Change trust on the same slot with 31 outstanding cancels.
    CHECK(loaded(APP, FALSE, "<title>Passive</title>"));
    CHECK(!dracula_web_app_take(HOST, APP, NULL, 0));
    CHECK(!dracula_web_app_send(HOST, APP, (const uint8_t *)"x", 1));
    CHECK(loaded(APP, TRUE, trusted) && consume(APP, "你好"));
    CHECK(!dracula_web_app_take(HOST, APP, NULL, 0));
    CHECK(show(APP, TRUE, "<p>replace</p>") == 1);
    dracula_web_close(HOST, APP);
    CHECK(!pane_at(lookup(HOST), APP) && pane_at(lookup(HOST), AI) == preview);
    gtk_window_close(lookup(HOST)->shell->window);
    CHECK(dracula_web_desktop_present(HOST, (const uint8_t *)title, strlen(title), WIDTH, HEIGHT, 0, 0, 2, 0, 1) == 2);
    CHECK(!gtk_widget_get_visible(GTK_WIDGET(window->window)));
    dracula_web_desktop_detach(HOST);
    dracula_web_desktop_detach(HOST);
    pump(200);
    CHECK(!desktops && readbacks == 2);
    puts("WebKitGTK visibility, sizing, isolation, offline rules, clipping, UTF-8, FIFO, replacement and teardown passed.");
    return 0;
}
