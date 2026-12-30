// Blood routes events to hosted siblings above the Metal view. Each pane is
// owned by its NSWindow, so closing the host also releases the WebKit view.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#import <WebKit/WebKit.h>
#include <math.h>
#include <stdint.h>
#include <string.h>

extern void *blood_mac_nswindow(uint64_t host);

// The fixed rule list contains no document data. Fail closed while it compiles
// and on compilation errors. All calls and the completion run on the UI thread.
static WKContentRuleList *offlineRules;
static uint32_t prepareRules(void) {
    static uint32_t state = 1;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        NSString *rules = @"[{\"trigger\":{\"url-filter\":\".*\"},\"action\":{\"type\":\"block\"}},"
                           "{\"trigger\":{\"url-filter\":\"^about:blank$\"},"
                           "\"action\":{\"type\":\"ignore-previous-rules\"}},"
                           "{\"trigger\":{\"url-filter\":\"^data:image/\"},"
                           "\"action\":{\"type\":\"ignore-previous-rules\"}}]";
        [WKContentRuleListStore.defaultStore compileContentRuleListForIdentifier:@"dracula.preview.offline.v1"
            encodedContentRuleList:rules completionHandler:^(WKContentRuleList *list, NSError *error) {
                offlineRules = list;
                state = list && !error ? 2 : 0;
            }];
    });
    return state;
}

// Suppress WebKit's out-of-page actions such as opening or downloading a link.
@interface DraculaPreview : WKWebView
@end
@implementation DraculaPreview
- (void)willOpenMenu:(NSMenu *)menu withEvent:(NSEvent *)event {
    [menu removeAllItems];
}
@end

// App pages can cancel a full burst before the next UI tick. Keep cancels
// behind their opens in the same FIFO. Blood still validates each frame.
enum { MaxMessageBytes = 65536, MaxMessages = 32, InboxCapacity = MaxMessages + 32, MaxCancelBytes = 256 };
static const char cancelPrefix[] = "{\"v\":1,\"kind\":\"cancel\",";

// Blood's event loop consumes application-defined events as wakeups. Do not
// call into the app while WebKit is dispatching a script message.
static void wakeHost(void) {
    NSEvent *event = [NSEvent otherEventWithType:NSEventTypeApplicationDefined
        location:NSZeroPoint modifierFlags:0 timestamp:0 windowNumber:0
        context:nil subtype:0 data1:0 data2:0];
    if (event) [NSApp postEvent:event atStart:NO];
}

// WKUserContentController retains its message handler. Keep only a weak
// reference back to the web view so closing the host releases the entire pane.
@interface DraculaInbox : NSObject <WKScriptMessageHandler>
@property(nonatomic, weak) WKWebView *sender;
@property(nonatomic, strong) NSMutableArray<NSData *> *messages;
@end

@implementation DraculaInbox
- (void)userContentController:(WKUserContentController *)controller didReceiveScriptMessage:(WKScriptMessage *)message {
    if (!NSThread.isMainThread || !_sender || message.webView != _sender ||
            !message.frameInfo.mainFrame || ![message.name isEqualToString:@"dracula"] ||
            ![message.body isKindOfClass:NSString.class] || _messages.count >= InboxCapacity) return;
    BOOL reserved = _messages.count >= MaxMessages;
    NSUInteger limit = reserved ? MaxCancelBytes : MaxMessageBytes;
    NSString *text = message.body;
    if (text.length == 0 || text.length > limit) return;
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    if (!data.length || data.length > limit || memchr(data.bytes, 0, data.length)) return;
    if (reserved && (data.length < sizeof(cancelPrefix)-1 ||
            memcmp(data.bytes, cancelPrefix, sizeof(cancelPrefix)-1))) return;
    [_messages addObject:data];
    if (_messages.count == 1) wakeHost();
}
@end

@interface DraculaWebPane : NSView <WKNavigationDelegate, WKUIDelegate>
@property(nonatomic) uint32_t slot;
@property(nonatomic) uint32_t status;
@property(nonatomic, strong) DraculaPreview *web;
@property(nonatomic, strong) NSData *document;
@property(nonatomic, strong) WKNavigation *pending;
@property(nonatomic) BOOL initialLoad;
@property(nonatomic, readonly) DraculaInbox *inbox;
@end

@implementation DraculaWebPane
- (instancetype)initWithFrame:(NSRect)frame trusted:(BOOL)trusted {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    WKWebViewConfiguration *config = [WKWebViewConfiguration new];
    if (@available(macOS 11.0, *)) config.defaultWebpagePreferences.allowsContentJavaScript = trusted;
    else return nil;
    config.preferences.javaScriptCanOpenWindowsAutomatically = NO;
    config.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
    config.allowsAirPlayForMediaPlayback = NO;
    [config.userContentController addContentRuleList:offlineRules];
    if (trusted) {
        _inbox = [DraculaInbox new];
        _inbox.messages = [NSMutableArray array];
        [config.userContentController addScriptMessageHandler:_inbox name:@"dracula"];
    }
    self.wantsLayer = YES;
    self.layer.masksToBounds = YES;
    _web = [[DraculaPreview alloc] initWithFrame:self.bounds configuration:config];
    _inbox.sender = _web;
    _web.navigationDelegate = self;
    _web.UIDelegate = self;
    _web.allowsLinkPreview = NO;
    [_web unregisterDraggedTypes];
    [self addSubview:_web];
    return self;
}

- (void)close {
    _inbox.sender = nil;
    [_inbox.messages removeAllObjects];
    if (_inbox) [_web.configuration.userContentController removeScriptMessageHandlerForName:@"dracula"];
    _web.navigationDelegate = nil;
    _web.UIDelegate = nil;
    [_web stopLoading];
    [self removeFromSuperview];
}

- (BOOL)matches:(const uint8_t *)bytes length:(NSUInteger)length {
    return _document && _document.length == length && !memcmp(_document.bytes, bytes, length);
}

- (void)showHTML:(const uint8_t *)bytes length:(NSUInteger)length {
    _document = [NSData dataWithBytes:bytes length:length];
    NSString *html = [[NSString alloc] initWithData:_document encoding:NSUTF8StringEncoding];
    if (html) {
        // A click may start a speculative connection before WebKit requests a
        // navigation decision. Turn external anchors into fragments as well.
        // Only touch attributes inside tags, not examples in ordinary text.
        html = [html stringByReplacingOccurrencesOfString:
            @"(?i)(<(?:a|area|link|base)(?=[\\s/])(?:[^<>\"']|\"[^\"]*\"|'[^']*')*?"
             "[\\s/](?:xlink:)?href\\s*=(?!\\s*[\"']?#)\\s*[\"']?)"
            withString:@"$1#" options:NSRegularExpressionSearch range:NSMakeRange(0, html.length)];
    }
    _web.hidden = YES;
    _pending = nil;
    [_web stopLoading];
    _initialLoad = html != nil;
    _pending = html ? [_web loadHTMLString:html baseURL:nil] : nil;
    _status = _pending ? 1 : 0;
}

- (void)webView:(WKWebView *)webView decidePolicyForNavigationAction:(WKNavigationAction *)action
    decisionHandler:(void (^)(WKNavigationActionPolicy))decide {
    BOOL allow = _initialLoad && action.targetFrame.mainFrame && action.navigationType == WKNavigationTypeOther
        && [action.request.URL.absoluteString isEqualToString:@"about:blank"];
    if (@available(macOS 11.3, *)) allow = allow && !action.shouldPerformDownload;
    decide(allow ? WKNavigationActionPolicyAllow : WKNavigationActionPolicyCancel);
}

// A fast edit can leave older about:blank policy callbacks in flight. Only
// close the gate for the current document, before its contents are parsed.
- (void)webView:(WKWebView *)webView didCommitNavigation:(WKNavigation *)navigation {
    if (navigation == _pending) _initialLoad = NO;
}

- (void)webView:(WKWebView *)webView decidePolicyForNavigationResponse:(WKNavigationResponse *)response
    decisionHandler:(void (^)(WKNavigationResponsePolicy))decide {
    BOOL allow = response.forMainFrame && response.canShowMIMEType
        && [response.response.URL.absoluteString isEqualToString:@"about:blank"];
    decide(allow ? WKNavigationResponsePolicyAllow : WKNavigationResponsePolicyCancel);
}

- (void)webView:(WKWebView *)webView didFinishNavigation:(WKNavigation *)navigation {
    if (!navigation || navigation != _pending) return;
    _initialLoad = NO;
    _pending = nil;
    _status = 2;
    _web.hidden = NO;
    if (_inbox) wakeHost();
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
    _initialLoad = NO;
    _pending = nil;
    _status = 0;
    _web.hidden = YES;
    _inbox.sender = nil;
    [_inbox.messages removeAllObjects];
}

- (void)webView:(WKWebView *)webView didFailNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    if (navigation && navigation == _pending) [self webViewWebContentProcessDidTerminate:webView];
}

- (void)webView:(WKWebView *)webView didFailProvisionalNavigation:(WKNavigation *)navigation withError:(NSError *)error {
    [self webView:webView didFailNavigation:navigation withError:error];
}

- (WKWebView *)webView:(WKWebView *)webView createWebViewWithConfiguration:(WKWebViewConfiguration *)configuration
    forNavigationAction:(WKNavigationAction *)action windowFeatures:(WKWindowFeatures *)features {
    return nil;
}

- (void)webView:(WKWebView *)webView runOpenPanelWithParameters:(WKOpenPanelParameters *)parameters
    initiatedByFrame:(WKFrameInfo *)frame completionHandler:(void (^)(NSArray<NSURL *> *))complete {
    complete(nil);
}

- (void)webView:(WKWebView *)webView requestMediaCapturePermissionForOrigin:(WKSecurityOrigin *)origin
    initiatedByFrame:(WKFrameInfo *)frame type:(WKMediaCaptureType)type decisionHandler:(void (^)(WKPermissionDecision))decide {
    decide(WKPermissionDecisionDeny);
}

- (void)webView:(WKWebView *)webView requestGeolocationPermissionForOrigin:(WKSecurityOrigin *)origin
    initiatedByFrame:(WKFrameInfo *)frame decisionHandler:(void (^)(WKPermissionDecision))decide {
    decide(WKPermissionDecisionDeny);
}
@end

static DraculaWebPane *findPane(NSView *root, uint32_t slot) {
    for (NSView *child in root.subviews) {
        if ([child isKindOfClass:DraculaWebPane.class] && ((DraculaWebPane *)child).slot == slot)
            return (DraculaWebPane *)child;
    }
    return nil;
}

static uint32_t syncPane(BOOL trusted, uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
        float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    if (!NSThread.isMainThread) return 0;
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        NSView *root = window.contentView;
        if (!root) return 0;
        DraculaWebPane *pane = findPane(root, slot);
        if (pane && (pane.inbox != nil) != trusted) {
            [pane close];
            pane = nil;
        }
        if (w <= 0 || h <= 0 || cw <= 0 || ch <= 0) {
            pane.hidden = YES;
            return pane.status;
        }
        if (!html || !len || len > 1048576 || memchr(html, 0, len) ||
                !isfinite(x + y + w + h + cx + cy + cw + ch)) {
            [pane close];
            return 0;
        }
        // Never reuse a trusted execution context or inbox for another page.
        BOOL changed = ![pane matches:html length:len];
        if (pane && changed && trusted) {
            [pane close];
            pane = nil;
        }
        uint32_t ready = prepareRules();
        if (ready != 2) return ready;
        // Blood coordinates start at the top left of the content view. Clip
        // the full viewport without relaying out the document as it scrolls.
        NSRect clip = NSMakeRect(cx, NSMaxY(root.bounds) - cy - ch, cw, ch);
        NSRect content = NSMakeRect(x - cx, cy + ch - y - h, w, h);
        if (!pane) {
            pane = [[DraculaWebPane alloc] initWithFrame:clip trusted:trusted];
            if (!pane) return 0;
            pane.slot = slot;
            [root addSubview:pane];
        }
        if (!NSEqualRects(pane.frame, clip)) pane.frame = clip;
        if (!NSEqualRects(pane.web.frame, content)) pane.web.frame = content;
        if (changed) [pane showHTML:html length:len];
        pane.hidden = pane.status == 0;
        return pane.status;
    }
}

uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
        float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return syncPane(NO, host, slot, html, len, x, y, w, h, cx, cy, cw, ch);
}

uint32_t dracula_web_app_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
        float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return syncPane(YES, host, slot, html, len, x, y, w, h, cx, cy, cw, ch);
}

static DraculaWebPane *readyApp(uint64_t host, uint32_t slot) {
    NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
    DraculaWebPane *pane = findPane(window.contentView, slot);
    return pane.inbox && pane.status == 2 ? pane : nil;
}

uint32_t dracula_web_app_send(uint64_t host, uint32_t slot, const uint8_t *bytes, uint64_t len) {
    if (!NSThread.isMainThread || !bytes || !len || len > MaxMessageBytes || memchr(bytes, 0, len)) return 0;
    @autoreleasepool {
        DraculaWebPane *pane = readyApp(host, slot);
        if (!pane) return 0;
        NSString *text = [[NSString alloc] initWithBytes:bytes length:len encoding:NSUTF8StringEncoding];
        if (!text) return 0;
        // Foundation can consume a leading BOM. It is data in a message.
        if (len >= 3 && !memcmp(bytes, "\xef\xbb\xbf", 3) &&
                [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding] < len)
            text = [@"\uFEFF" stringByAppendingString:text];
        if (@available(macOS 11.0, *)) {
            [pane.web callAsyncJavaScript:@"window.__draculaReceive(message)"
                arguments:@{@"message": text} inFrame:nil inContentWorld:WKContentWorld.pageWorld
                completionHandler:nil];
            return 1;
        }
        return 0;
    }
}

uint64_t dracula_web_app_take(uint64_t host, uint32_t slot, uint8_t *out, uint64_t cap) {
    if (!NSThread.isMainThread) return 0;
    @autoreleasepool {
        NSMutableArray<NSData *> *messages = readyApp(host, slot).inbox.messages;
        NSData *first = messages.firstObject;
        NSUInteger size = first.length;
        if (size && out && cap >= size) {
            memcpy(out, first.bytes, size);
            [messages removeObjectAtIndex:0];
        }
        return size;
    }
}

void dracula_web_close(uint64_t host, uint32_t slot) {
    if (!NSThread.isMainThread) return;
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        [findPane(window.contentView, slot) close];
    }
}
