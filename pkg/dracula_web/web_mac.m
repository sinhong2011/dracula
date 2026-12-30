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

@interface DraculaWebPane : NSView <WKNavigationDelegate, WKUIDelegate>
@property(nonatomic) uint32_t slot;
@property(nonatomic) uint32_t status;
@property(nonatomic, strong) DraculaPreview *web;
@property(nonatomic, strong) NSData *document;
@property(nonatomic, strong) WKNavigation *pending;
@property(nonatomic) BOOL initialLoad;
@end

@implementation DraculaWebPane
- (instancetype)initWithFrame:(NSRect)frame {
    self = [super initWithFrame:frame];
    if (!self) return nil;
    WKWebViewConfiguration *config = [WKWebViewConfiguration new];
    if (@available(macOS 11.0, *)) config.defaultWebpagePreferences.allowsContentJavaScript = NO;
    else return nil;
    config.preferences.javaScriptCanOpenWindowsAutomatically = NO;
    config.websiteDataStore = WKWebsiteDataStore.nonPersistentDataStore;
    config.allowsAirPlayForMediaPlayback = NO;
    [config.userContentController addContentRuleList:offlineRules];
    self.wantsLayer = YES;
    self.layer.masksToBounds = YES;
    _web = [[DraculaPreview alloc] initWithFrame:self.bounds configuration:config];
    _web.navigationDelegate = self;
    _web.UIDelegate = self;
    _web.allowsLinkPreview = NO;
    [_web unregisterDraggedTypes];
    [self addSubview:_web];
    return self;
}

- (void)showHTML:(const uint8_t *)bytes length:(NSUInteger)length {
    if (_document && _document.length == length && !memcmp(_document.bytes, bytes, length)) return;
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
}

- (void)webViewWebContentProcessDidTerminate:(WKWebView *)webView {
    _initialLoad = NO;
    _pending = nil;
    _status = 0;
    _web.hidden = YES;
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

uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t len,
        float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    if (!NSThread.isMainThread) return 0;
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        NSView *root = window.contentView;
        if (!root) return 0;
        DraculaWebPane *pane = findPane(root, slot);
        if (w <= 0 || h <= 0 || cw <= 0 || ch <= 0) {
            pane.hidden = YES;
            return pane.status;
        }
        if (!html || !len || !isfinite(x + y + w + h + cx + cy + cw + ch)) {
            pane.hidden = YES;
            return 0;
        }
        uint32_t ready = prepareRules();
        if (ready != 2) return ready;
        // Blood coordinates start at the top left of the content view. Clip
        // the full viewport without relaying out the document as it scrolls.
        NSRect clip = NSMakeRect(cx, NSMaxY(root.bounds) - cy - ch, cw, ch);
        NSRect content = NSMakeRect(x - cx, cy + ch - y - h, w, h);
        if (!pane) {
            pane = [[DraculaWebPane alloc] initWithFrame:clip];
            if (!pane) return 0;
            pane.slot = slot;
            [root addSubview:pane];
        }
        if (!NSEqualRects(pane.frame, clip)) pane.frame = clip;
        if (!NSEqualRects(pane.web.frame, content)) pane.web.frame = content;
        [pane showHTML:html length:len];
        pane.hidden = pane.status == 0;
        return pane.status;
    }
}

void dracula_web_close(uint64_t host, uint32_t slot) {
    if (!NSThread.isMainThread) return;
    @autoreleasepool {
        NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
        DraculaWebPane *pane = findPane(window.contentView, slot);
        [pane.web stopLoading];
        [pane removeFromSuperview];
    }
}
