// A plain AppKit program. The title, total and toolbar buttons are native
// siblings of two independently mounted Dracula counters.
#import <AppKit/AppKit.h>
#include "dracula.h"
#include <stdio.h>
#include <string.h>

static NSDictionary *message(const char *bytes, int length) {
    if (length <= 0) return nil;
    NSData *data = [NSData dataWithBytes:bytes length:(NSUInteger)length];
    id object = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
    return [object isKindOfClass:NSDictionary.class] ? object : nil;
}

static NSDictionary *request(DraculaView *view, const char *command) {
    char bytes[DRACULA_BUFFER];
    int count = dracula_call(view, command, bytes, sizeof bytes);
    return message(bytes, count);
}

static NSDictionary *state(DraculaView *view) { return request(view, "{\"op\":\"get\"}"); }

static NSDictionary *nextEvent(DraculaView *view) {
    char bytes[DRACULA_BUFFER];
    int count = dracula_take(view, bytes, sizeof bytes);
    return message(bytes, count);
}

static NSView *native(DraculaView *view) { return (__bridge NSView *)dracula_native(view); }

// Keep translucent controls legible even in an offscreen AppKit snapshot.
@interface CounterBackground : NSView
@end
@implementation CounterBackground
- (void)drawRect:(NSRect)rect { [NSColor.windowBackgroundColor setFill]; NSRectFill(rect); }
@end

@interface CounterHost : NSObject <NSWindowDelegate> {
    NSWindow *_window;
    NSTextField *_total;
    NSView *_leftPane, *_rightPane;
    DraculaModule *_module;
    DraculaView *_left, *_right;
    NSTimer *_events;
    BOOL _leftDark;
}
- (BOOL)open:(const char *)path;
- (void)run;
- (int)test;
- (BOOL)shutdown;
@end

@implementation CounterHost
- (BOOL)open:(const char *)path {
    _module = dracula_open(path);
    if (!_module) return NO;
    _window = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 730, 298)
        styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable |
                  NSWindowStyleMaskResizable | NSWindowStyleMaskMiniaturizable
        backing:NSBackingStoreBuffered defer:NO];
    _window.releasedWhenClosed = NO;
    _window.title = @"Dracula in AppKit";
    _window.contentMinSize = NSMakeSize(620, 250);
    [_window center];
    _window.contentView = [[CounterBackground alloc] initWithFrame:_window.contentView.bounds];
    NSView *root = _window.contentView;
    _total = [NSTextField labelWithString:@""];
    _total.font = [NSFont monospacedDigitSystemFontOfSize:18 weight:NSFontWeightSemibold];
    NSButton *reset = [NSButton buttonWithTitle:@"Reset counters" target:self action:@selector(reset:)];
    NSButton *theme = [NSButton buttonWithTitle:@"Swap themes" target:self action:@selector(swapThemes:)];
    _leftPane = [[NSView alloc] init];
    _rightPane = [[NSView alloc] init];
    for (NSView *view in @[_total, reset, theme, _leftPane, _rightPane]) {
        view.translatesAutoresizingMaskIntoConstraints = NO;
        [root addSubview:view];
    }
    [NSLayoutConstraint activateConstraints:@[
        [_total.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:20],
        [_total.centerYAnchor constraintEqualToAnchor:root.topAnchor constant:32],
        [reset.centerYAnchor constraintEqualToAnchor:_total.centerYAnchor],
        [theme.centerYAnchor constraintEqualToAnchor:_total.centerYAnchor],
        [reset.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-20],
        [theme.trailingAnchor constraintEqualToAnchor:reset.leadingAnchor constant:-8],
        [_leftPane.leadingAnchor constraintEqualToAnchor:root.leadingAnchor constant:20],
        [_leftPane.topAnchor constraintEqualToAnchor:root.topAnchor constant:62],
        [_leftPane.bottomAnchor constraintEqualToAnchor:root.bottomAnchor constant:-20],
        [_rightPane.leadingAnchor constraintEqualToAnchor:_leftPane.trailingAnchor constant:12],
        [_rightPane.topAnchor constraintEqualToAnchor:_leftPane.topAnchor],
        [_rightPane.bottomAnchor constraintEqualToAnchor:_leftPane.bottomAnchor],
        [_rightPane.widthAnchor constraintEqualToAnchor:_leftPane.widthAnchor],
        [_rightPane.trailingAnchor constraintEqualToAnchor:root.trailingAnchor constant:-20]
    ]];
    [root layoutSubtreeIfNeeded];
    _left = dracula_attach(_module, (__bridge void *)_leftPane,
        "{\"count\":2,\"dark\":false,\"locale\":\"en\"}");
    _right = dracula_attach(_module, (__bridge void *)_rightPane,
        "{\"count\":8,\"dark\":true,\"locale\":\"zh-Hant\"}");
    if (!_left || !_right) return NO;
    [self refreshTotal];
    return YES;
}

- (void)refreshTotal {
    NSNumber *a = state(_left)[@"count"];
    NSNumber *b = state(_right)[@"count"];
    _total.stringValue = a && b ? [NSString stringWithFormat:@"Total  %ld",
        (long)(a.integerValue + b.integerValue)] : @"Counter unavailable";
}

- (void)reset:(id)sender {
    request(_left, "{\"op\":\"set\",\"count\":0}");
    request(_right, "{\"op\":\"set\",\"count\":0}");
    [self refreshTotal];
}

- (void)swapThemes:(id)sender {
    const char *dark = "{\"op\":\"theme\",\"dark\":true}";
    const char *light = "{\"op\":\"theme\",\"dark\":false}";
    _leftDark = !_leftDark;
    request(_left, _leftDark ? dark : light);
    request(_right, _leftDark ? light : dark);
}

- (void)run {
    _window.delegate = self;
    NSMenu *menu = [[NSMenu alloc] init];
    NSMenuItem *application = [[NSMenuItem alloc] init];
    [menu addItem:application];
    application.submenu = [[NSMenu alloc] init];
    NSMenuItem *quit = [application.submenu addItemWithTitle:@"Quit counters"
        action:@selector(performClose:) keyEquivalent:@"q"];
    quit.target = _window;
    NSApp.mainMenu = menu;
    [_window makeKeyAndOrderFront:nil];
    [NSApp activateIgnoringOtherApps:NO];
    __weak CounterHost *host = self;
    _events = [NSTimer scheduledTimerWithTimeInterval:1.0 / 30.0 repeats:YES block:^(NSTimer *timer) {
        CounterHost *current = host;
        if (!current) { [timer invalidate]; return; }
        BOOL changed = NO;
        while (nextEvent(current->_left)) changed = YES;
        while (nextEvent(current->_right)) changed = YES;
        if (changed) [current refreshTotal];
    }];
    [NSApp run];
}

- (void)windowWillClose:(NSNotification *)notification {
    [_events invalidate];
    [NSApp stop:nil];
}

- (BOOL)shutdown {
    [_events invalidate];
    if (_left) dracula_detach(_left);
    if (_right) dracula_detach(_right);
    _window.delegate = nil;
    if (_window.isVisible) [_window close];
    return !_module || dracula_close(_module);
}

// Read the actual AppKit composite. A blank fallback surface fails even if
// the dynamic library answered the host's JSON calls.
static BOOL rendered(DraculaView *view) {
    NSView *child = native(view);
    [child display];
    NSBitmapImageRep *bitmap = [child bitmapImageRepForCachingDisplayInRect:child.bounds];
    if (!bitmap || bitmap.pixelsWide < 260 || bitmap.pixelsHigh < 150) return NO;
    [child cacheDisplayInRect:child.bounds toBitmapImageRep:bitmap];
    CGFloat low = 1, high = 0;
    for (NSInteger y = 0; y < bitmap.pixelsHigh; y += 7) {
        for (NSInteger x = 0; x < bitmap.pixelsWide; x += 7) {
            NSColor *c = [[bitmap colorAtX:x y:y] colorUsingColorSpace:NSColorSpace.sRGBColorSpace];
            CGFloat brightness = (c.redComponent + c.greenComponent + c.blueComponent) / 3;
            low = MIN(low, brightness);
            high = MAX(high, brightness);
            if (high - low > 0.15) return dracula_frames(view) > 0;
        }
    }
    return NO;
}

// Deliver real AppKit events directly to the child without moving the user's
// pointer, sending global input, or bringing the test window to the front.
static BOOL clickIncrement(DraculaView *view) {
    NSView *child = native(view);
    NSDictionary *reply = state(view);
    NSPoint point = NSMakePoint([reply[@"x"] doubleValue], [reply[@"y"] doubleValue]);
    if (point.x <= 0 || point.y <= 0 || !NSPointInRect(point, child.bounds)) return NO;
    NSPoint location = [child convertPoint:point toView:nil];
    for (int up = 0; up < 2; ++up) {
        NSEvent *event = [NSEvent mouseEventWithType:up ? NSEventTypeLeftMouseUp : NSEventTypeLeftMouseDown
            location:location modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime
            windowNumber:child.window.windowNumber context:nil eventNumber:up + 1 clickCount:1 pressure:up ? 0 : 1];
        if (up) [child mouseUp:event]; else [child mouseDown:event];
        [child displayIfNeeded];
    }
    return child.window.firstResponder == child;
}

#define CHECK(condition) do { if (!(condition)) { \
    fprintf(stderr, "AppKit check failed at %d: %s\n", __LINE__, #condition); return 1; \
} } while (0)

- (int)test {
    _window.ignoresMouseEvents = YES;
    _window.alphaValue = 0;
    [_window orderBack:nil];
    [_window.contentView layoutSubtreeIfNeeded];
    CHECK(!dracula_close(_module));
    CHECK(native(_left).superview == _leftPane && native(_right).superview == _rightPane);
    CHECK(rendered(_left) && rendered(_right));
    CHECK([state(_left)[@"count"] isEqual:@2] && [state(_right)[@"count"] isEqual:@8]);
    CHECK(clickIncrement(_left));
    NSDictionary *event = nextEvent(_left);
    CHECK([event[@"event"] isEqual:@"changed"] && [event[@"count"] isEqual:@3]);
    CHECK(!nextEvent(_right) && !nextEvent(_left));
    [self refreshTotal];
    CHECK([_total.stringValue isEqualToString:@"Total  11"]);
    CHECK([request(_right, "{\"op\":\"set\",\"count\":17}")[@"count"] isEqual:@17]);
    CHECK([state(_left)[@"count"] isEqual:@3] && !nextEvent(_right));
    [self swapThemes:nil];
    CHECK([state(_left)[@"dark"] boolValue] && ![state(_right)[@"dark"] boolValue]);
    CGFloat before = NSWidth(native(_right).bounds);
    uint64_t frames = dracula_frames(_right);
    [_window setContentSize:NSMakeSize(846, 374)];
    [_window.contentView layoutSubtreeIfNeeded];
    CHECK(NSWidth(native(_right).bounds) > before);
    CHECK(rendered(_right) && dracula_frames(_right) > frames);
    CHECK(clickIncrement(_right));
    CHECK([nextEvent(_right)[@"count"] isEqual:@18]);
    NSView *focused = native(_right);
    [focused keyDown:[NSEvent keyEventWithType:NSEventTypeKeyDown location:NSZeroPoint
        modifierFlags:0 timestamp:NSProcessInfo.processInfo.systemUptime windowNumber:_window.windowNumber
        context:nil characters:@" " charactersIgnoringModifiers:@" " isARepeat:NO keyCode:49]];
    CHECK([nextEvent(_right)[@"count"] isEqual:@19]);
    id<NSTextInputClient> editor = (id<NSTextInputClient>)focused;
    NSRange none = NSMakeRange(NSNotFound, 0);
    [editor setMarkedText:@"繁中" selectedRange:NSMakeRange(1, 1) replacementRange:none];
    CHECK(editor.hasMarkedText && NSEqualRanges(editor.selectedRange, NSMakeRange(1, 1)));
    [editor insertText:@"繁中" replacementRange:none];
    CHECK(!editor.hasMarkedText && !nextEvent(_right));
    dracula_detach(_left);
    _left = NULL;
    CHECK(!_leftPane.subviews.count && [state(_right)[@"count"] isEqual:@19]);
    _left = dracula_attach(_module, (__bridge void *)_leftPane,
        "{\"count\":4,\"dark\":false,\"locale\":\"zh-Hans\"}");
    CHECK(_left && rendered(_left) && [state(_left)[@"count"] isEqual:@4]);
    [native(_left) removeFromSuperview];
    CHECK(!native(_left) && !state(_left) && native(_right));
    [_window close];
    CHECK(!native(_right) && !state(_right));
    puts("AppKit passed live pixels, independent views, mouse and keyboard input, host calls and events, resize, reattach and closing.");
    return 0;
}
@end

int main(int argc, const char **argv) {
    @autoreleasepool {
        if (argc < 2 || argc > 3 || (argc == 3 && strcmp(argv[2], "--test"))) {
            fprintf(stderr, "usage: %s /absolute/path/Counter.dylib [--test]\n", argv[0]);
            return 2;
        }
        BOOL test = argc == 3;
        [NSApplication sharedApplication];
        [NSApp setActivationPolicy:test ? NSApplicationActivationPolicyAccessory : NSApplicationActivationPolicyRegular];
        if (test) [NSApp finishLaunching];
        CounterHost *host = [[CounterHost alloc] init];
        int status = 0;
        if (![host open:argv[1]]) {
            fprintf(stderr, "Could not load or attach Dracula views. Check the absolute library path and ABI.\n");
            status = 3;
        } else if (test) {
            status = [host test];
        } else {
            [host run];
        }
        if (![host shutdown]) return 4;
        return status;
    }
}
