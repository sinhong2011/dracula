// Run in a logged-in macOS session from the repository root:
// clang -std=c23 -fobjc-arc -Wall -Wextra -Werror tools/web_mac_test.m \
//   -framework AppKit -framework WebKit -framework QuartzCore -o /tmp/dracula-web-test
// /tmp/dracula-web-test
// The host is an offscreen NSWindow. All web content is local.
#import "../pkg/dracula_web/web_mac.m"
#include <assert.h>

#ifdef NDEBUG
#error This test requires assertions to be enabled.
#endif

static NSWindow *window;
void *blood_mac_nswindow(uint64_t host) {
    return host == 1 ? (__bridge void *)window : NULL;
}

static void pump(void) {
    @autoreleasepool {
        [NSRunLoop.mainRunLoop runUntilDate:[NSDate dateWithTimeIntervalSinceNow:0.01]];
    }
}

static DraculaWebPane *load(BOOL app, uint32_t slot, NSString *text) {
    NSData *html = [text dataUsingEncoding:NSUTF8StringEncoding];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:10];
    while (deadline.timeIntervalSinceNow > 0) {
        uint32_t code = (app ? dracula_web_app_sync : dracula_web_sync)(
            1, slot, html.bytes, html.length, 0, 0, 360, 200, 0, 0, 360, 200);
        assert(code != 0);
        if (code == 2) return findPane(window.contentView, slot);
        pump();
    }
    abort();
}

static void expectText(uint32_t slot, NSString *text) {
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
    while (!dracula_web_app_take(1, slot, NULL, 0) && deadline.timeIntervalSinceNow > 0) pump();
    uint8_t out[MaxMessageBytes];
    assert(dracula_web_app_take(1, slot, out, data.length - 1) == data.length);
    assert(dracula_web_app_take(1, slot, out, sizeof(out)) == data.length);
    assert(!memcmp(data.bytes, out, data.length));
}

static void sendText(NSString *text) {
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    assert(dracula_web_app_send(1, 1, data.bytes, data.length) == 1);
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 360, 200)
            styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
        NSString *doc = @"<meta charset='utf-8'><script>"
            "const send = s => window.webkit.messageHandlers.dracula.postMessage(s);"
            "const frame = (kind,i) => JSON.stringify({v:1,kind,id:String(i).padStart(24,'0'),name:'load',payload:{}});"
            "window.__draculaReceive = s => {"
            " if(s==='burst'){ for(let i=0;i<33;i++) send(String(i)) }"
            " else if(s==='cancelBurst') {"
            "  for(let i=0;i<32;i++) send(frame('open',i));"
            "  send(frame('ack',0));send(frame('cancel',0).replace(',\"id\"',' ,\"id\"'));"
            "  send(frame('cancel',0).padEnd(257));send(frame('cancel',0).padEnd(254)+'界');"
            "  for(let i=0;i<33;i++) send(frame('cancel',i).padEnd(i===0?256:0));"
            " } else send(s)"
            "};"
            "send({});send('');send('a\\x00b');send('界'.repeat(30000));send('ready');"
            "</script>";
        DraculaWebPane *first = load(YES, 1, doc);
        assert(first.inbox && !dracula_web_app_take(1, 2, NULL, 0));
        expectText(1, @"ready");
        assert(load(YES, 1, doc) == first);
        assert(!dracula_web_app_send(1, 1, NULL, 1));
        assert(!dracula_web_app_send(1, 1, (const uint8_t *)"a\0b", 3));
        assert(!dracula_web_app_send(1, 1, (const uint8_t *)"\xff", 1));
        assert(!dracula_web_app_send(1, 1, (const uint8_t *)"a", 65537));
        NSString *echo = @"\uFEFF繁體中文 👋 \n '\" \\ </script>";
        sendText(echo);
        expectText(1, echo);
        NSString *limit = [@"" stringByPaddingToLength:65536 withString:@"x" startingAtIndex:0];
        sendText(limit);
        expectText(1, limit);
        sendText(@"burst");
        NSDate *deadline = [NSDate dateWithTimeIntervalSinceNow:5];
        while (first.inbox.messages.count < 32 && deadline.timeIntervalSinceNow > 0) pump();
        NSDate *settle = [NSDate dateWithTimeIntervalSinceNow:0.2];
        while (settle.timeIntervalSinceNow > 0) pump();
        assert(first.inbox.messages.count == 32);
        for (int i = 0; i < 32; ++i) expectText(1, [@(i) stringValue]);
        assert(!dracula_web_app_take(1, 1, NULL, 0));

        // Only compact canonical cancels get the 32 extra slots. Check
        // FIFO order and both the byte limit and the count limit.
        sendText(@"cancelBurst");
        deadline = [NSDate dateWithTimeIntervalSinceNow:5];
        while (first.inbox.messages.count < 64 && deadline.timeIntervalSinceNow > 0) pump();
        settle = [NSDate dateWithTimeIntervalSinceNow:0.2];
        while (settle.timeIntervalSinceNow > 0) pump();
        assert(first.inbox.messages.count == 64);
        for (int i = 0; i < 64; ++i) {
            NSString *s = [NSString stringWithFormat:
                @"{\"v\":1,\"kind\":\"%@\",\"id\":\"%024d\",\"name\":\"load\",\"payload\":{}}",
                i < 32 ? @"open" : @"cancel", i % 32];
            if (i == 32) s = [s stringByPaddingToLength:256 withString:@" " startingAtIndex:0];
            expectText(1, s);
        }
        assert(!dracula_web_app_take(1, 1, NULL, 0));

        DraculaWebPane *second = load(YES, 2, doc);
        assert(second != first);
        assert(!dracula_web_app_take(1, 1, NULL, 0));
        expectText(2, @"ready");
        sendText(@"discard on replacement");
        DraculaWebPane *replacement = load(YES, 1, [doc stringByAppendingString:@"v2"]);
        assert(replacement != first && !first.inbox.sender);
        expectText(1, @"ready");
        sendText(@"discard on mode switch");
        DraculaWebPane *preview = load(NO, 1, doc);
        assert(!preview.inbox && !replacement.inbox.sender);
        assert(!preview.web.configuration.defaultWebpagePreferences.allowsContentJavaScript);
        assert(!dracula_web_app_send(1, 1, (const uint8_t *)"x", 1));
        assert(!dracula_web_app_take(1, 1, NULL, 0));
        assert(load(YES, 1, doc) != preview);
        expectText(1, @"ready");
        dracula_web_close(1, 1);
        dracula_web_close(1, 2);
        assert(!findPane(window.contentView, 1) && !findPane(window.contentView, 2));
        assert(!dracula_web_app_take(1, 1, NULL, 0));
        puts("WKWebView app messages, bounds, isolation and preview passed");
    }
}
