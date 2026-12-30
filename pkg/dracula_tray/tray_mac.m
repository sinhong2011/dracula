#import <AppKit/AppKit.h>
#include <stdbool.h>
#include <stdint.h>
#include <string.h>

enum { TrayShow = 1, TrayQuit = 2, MaxLabel = 127 };

// Copy the Blood slice before it goes out of scope. NSString.length counts
// UTF-16 code units, including two for a supplementary character.
static NSString *label(const uint8_t *text, size_t bytes) {
    if (!text || !bytes || bytes > 3 * MaxLabel || memchr(text, 0, bytes)) return nil;
    NSString *s = [[NSString alloc] initWithBytes:text length:bytes encoding:NSUTF8StringEncoding];
    // Foundation strips a leading UTF-8 BOM. In a length-delimited label it
    // is a character and still counts toward the same limit as on Windows.
    if (s && bytes >= 3 && !memcmp(text, "\xef\xbb\xbf", 3)
        && [s lengthOfBytesUsingEncoding:NSUTF8StringEncoding] < bytes)
        s = [@"\uFEFF" stringByAppendingString:s];
    return s.length && s.length <= MaxLabel ? s : nil;
}

// AppKit sends actions on the main thread. Never call back into Blood while
// tracking a menu, and never replace the application's delegate or main menu.
@interface DraculaTrayTarget : NSObject
@property(nonatomic, strong) NSStatusItem *item;
@property(nonatomic, strong) NSMenu *menu;
@property(nonatomic) uint32_t pending;
@property(nonatomic) BOOL tracking;
@end

static DraculaTrayTarget *tray;

@implementation DraculaTrayTarget
+ (NSStatusItem *)statusItem { return tray.item; }
+ (NSMenu *)statusMenu { return tray.menu; }

+ (void)showMenu {
    DraculaTrayTarget *owner = tray;
    if (!owner || owner.tracking) return;
    NSStatusBarButton *button = owner.item.button;
    NSPoint origin = NSMakePoint(0, button.isFlipped ? NSMaxY(button.bounds) : 0);
    owner.tracking = YES;
    [button highlight:YES];
    [owner.menu popUpMenuPositioningItem:nil atLocation:origin inView:button];
    [button highlight:NO];
    owner.tracking = NO;
}

- (void)show:(id)sender {
    if (_pending != TrayQuit) _pending = TrayShow;
}

- (void)quit:(id)sender { _pending = TrayQuit; }

- (void)click:(NSStatusBarButton *)button {
    NSEvent *event = NSApp.currentEvent;
    if (event.type == NSEventTypeRightMouseUp || (event.modifierFlags & NSEventModifierFlagControl)) {
        [DraculaTrayTarget showMenu];
    } else {
        [self show:button];
    }
}
@end

bool dracula_tray_supported(void) { return true; }

bool dracula_tray_valid_label(const uint8_t *text, size_t bytes) {
    @autoreleasepool { return label(text, bytes) != nil; }
}

bool dracula_tray_open(const uint8_t *title, size_t title_len,
                       const uint8_t *show, size_t show_len,
                       const uint8_t *quit, size_t quit_len) {
    if (![NSThread isMainThread] || tray) return false;
    @autoreleasepool {
        NSString *name = label(title, title_len);
        NSString *showText = label(show, show_len);
        NSString *quitText = label(quit, quit_len);
        if (!name || !showText || !quitText) return false;

        [NSApplication sharedApplication];
        NSStatusItem *item = [NSStatusBar.systemStatusBar statusItemWithLength:NSSquareStatusItemLength];
        NSStatusBarButton *button = item.button;
        if (!button) {
            if (item) [NSStatusBar.systemStatusBar removeStatusItem:item];
            return false;
        }
        DraculaTrayTarget *owner = [DraculaTrayTarget new];
        owner.item = item;
        owner.menu = [[NSMenu alloc] initWithTitle:name];
        [owner.menu addItemWithTitle:showText action:@selector(show:) keyEquivalent:@""].target = owner;
        [owner.menu addItemWithTitle:quitText action:@selector(quit:) keyEquivalent:@""].target = owner;

        button.toolTip = name;
        button.accessibilityLabel = name;
        if (@available(macOS 11.0, *)) {
            button.image = [NSImage imageWithSystemSymbolName:@"moon.stars.fill" accessibilityDescription:name];
        }
        if (!button.image) button.title = [name substringWithRange:[name rangeOfComposedCharacterSequenceAtIndex:0]];
        button.target = owner;
        button.action = @selector(click:);
        [button sendActionOn:NSEventMaskLeftMouseUp | NSEventMaskRightMouseUp];
        tray = owner;
        return true;
    }
}

uint32_t dracula_tray_poll(void) {
    // Blood's AppKit loop already delivers status bar events via sendEvent:.
    // Do not dequeue events belonging to the application's windows here.
    if (![NSThread isMainThread]) return 0;
    uint32_t result = tray.pending;
    tray.pending = 0;
    return result;
}

void dracula_tray_close(void) {
    if (![NSThread isMainThread] || !tray) return;
    @autoreleasepool {
        DraculaTrayTarget *owner = tray;
        tray = nil;
        if (owner.tracking) [owner.menu cancelTrackingWithoutAnimation];
        owner.item.button.target = nil;
        owner.item.button.action = NULL;
        for (NSMenuItem *item in owner.menu.itemArray) {
            item.target = nil;
            item.action = NULL;
        }
        [NSStatusBar.systemStatusBar removeStatusItem:owner.item];
    }
}
