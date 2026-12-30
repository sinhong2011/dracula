// Only the disposable review app links this observer. Each byte on its
// private pipe marks an observed state or the first unavailable control.
#import <AppKit/AppKit.h>
#include <stdlib.h>
#include <unistd.h>

@interface DraculaTrayTarget : NSObject
+ (NSStatusItem *)statusItem;
+ (NSMenu *)statusMenu;
@end

static int output;
static __weak NSWindow *primary;

static BOOL report(char state) {
    return write(output, &state, 1) == 1;
}

static void checkStep(unsigned step);

static void schedule(unsigned step) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 30 * NSEC_PER_MSEC), dispatch_get_main_queue(), ^{
        checkStep(step);
    });
}

static void checkStep(unsigned step) {
    static NSTimeInterval hiddenSince;
    // Follow this process's original window even while hidden. A replacement
    // window or a discarded one must not count as a successful hide/restore.
    NSWindow *window = primary;
    if (step == 0) {
        for (NSWindow *candidate in NSApp.windows) {
            if (candidate.level != NSNormalWindowLevel || candidate.parentWindow ||
                [candidate isKindOfClass:NSPanel.class] || !(candidate.styleMask & NSWindowStyleMaskTitled)) continue;
            if (window) { report('A'); return; }
            window = candidate;
        }
        if (!window) { schedule(step); return; }
    }
    if (!window) { report('W'); return; }
    if (window.sharingType == NSWindowSharingNone) { report('P'); return; }
    BOOL visible = window.visible;
    if (window.miniaturized || visible != (step % 2 == 0)) {
        hiddenSince = 0;
        schedule(step);
        return;
    }
    if (!visible) {
        // A closing window can briefly disappear before deallocation.
        NSTimeInterval now = NSProcessInfo.processInfo.systemUptime;
        if (!hiddenSince) hiddenSince = now;
        if (now - hiddenSince < 0.1) { schedule(step); return; }
        hiddenSince = 0;
    }
    primary = window;
    if (!report(visible ? 'V' : 'H')) return;

    if (step == 0 || step == 2) {
        if (![window standardWindowButton:NSWindowCloseButton].enabled) { report('C'); return; }
        [window performClose:nil];
    } else if (step == 1) {
        NSStatusItem *item = DraculaTrayTarget.statusItem;
        if (!item.visible || !item.button.enabled || !item.button.action ||
            ![item.button.target isKindOfClass:DraculaTrayTarget.class]) { report('B'); return; }
        [item.button performClick:nil];
    } else {
        NSMenu *menu = DraculaTrayTarget.statusMenu;
        [menu update];
        SEL action = NSSelectorFromString(step == 3 ? @"show:" : @"quit:");
        id target = DraculaTrayTarget.statusItem.button.target;
        if (!menu || ![target isKindOfClass:DraculaTrayTarget.class]) { report('M'); return; }
        NSInteger index = [menu indexOfItemWithTarget:target andAction:action];
        if (index < 0 || ![menu itemAtIndex:index].enabled) { report('M'); return; }
        [menu performActionForItemAtIndex:index];
        if (step == 4) { report('Q'); return; } // Parent must observe exit status 0.
    }
    schedule(step + 1);
}

@interface DraculaTrayReview : NSObject @end
@implementation DraculaTrayReview
+ (void)load {
    const char *fd = getenv("DRACULA_TRAY_REVIEW_FD");
    if (!fd || (output = atoi(fd)) < 3) return;
    schedule(0);
}
@end
