// clang -fobjc-arc -std=c23 -Wall -Wextra -Werror -framework AppKit -framework QuartzCore tools/mac_glass_test.m -o /tmp/mac-glass-test
// Substitute only the host lookup. Both windows and their controls are genuine
// AppKit objects. Neither window is ordered on screen or takes keyboard focus.
#import "../pkg/dracula/glass_mac.m"
#include <assert.h>
#include <stdio.h>

static NSWindow *windows[2];

void *blood_mac_nswindow(uint64_t host) {
    return host && host <= 2 ? (__bridge void *)windows[host - 1] : NULL;
}

#define TEXT(x) ((const uint8_t *)x), sizeof(x)-1

static void beginBar(void) {
    assert(dracula_glass_begin(1, 1, TEXT("New project"), 1, 12, 16, 13, 18, 500));
    assert(dracula_glass_action(1, 1, 0, 11, TEXT("Search"), TEXT("magnifyingglass"), 1));
    assert(dracula_glass_action(1, 1, 1, 22, TEXT("新增"), TEXT("plus"), 1));
}

static void overlays(DraculaGlassBar *bar, NSPoint target) {
    NSView *root = bar.superview;
    NSButton *add = bar.buttons[1];
    NSButton *search = bar.buttons[0];
    [add performClick:nil];
    [windows[0] makeFirstResponder:add];
    beginBar();
    assert(!dracula_glass_block(1, 1, NAN, 0, 600, 420));
    assert(!dracula_glass_block(1, 1, 0, 0, 0, 420));
    assert(!dracula_glass_block(1, 2, 0, 0, 600, 420));
    assert(dracula_glass_block(1, 1, 0, 0, 600, 420));
    assert(dracula_glass_finish(1, 1, 2));
    assert(bar.blocked && !bar.hidden && bar.accessibilityHidden);
    assert(!add.enabled && !search.enabled && add.accessibilityHidden);
    assert(![bar hitTest:target] && windows[0].firstResponder != add);
    assert(!dracula_glass_pop(1, 1));
    [add accessibilityPerformPress];
    [add performClick:nil];
    [bar pressed:add];
    assert(!dracula_glass_pop(1, 1));
    assert(findBar(windows[1].contentView, 1).buttons[1].enabled);

    // A local backdrop can protect one action without disabling its neighbor.
    NSRect rect = [add convertRect:add.bounds toView:root];
    CGFloat y = NSHeight(root.bounds) - NSMaxY(rect);
    beginBar();
    assert(dracula_glass_block(1, 1, NSMinX(rect), y, NSWidth(rect), NSHeight(rect)));
    assert(dracula_glass_finish(1, 1, 2));
    assert(!bar.blocked && !bar.accessibilityHidden && !add.enabled && search.enabled);
    assert(![bar hitTest:target]);
    [search performClick:nil];
    assert(dracula_glass_pop(1, 1) == 11);

    // A fractional edge leaves the right half of the same button usable.
    beginBar();
    assert(dracula_glass_block(1, 1, NSMinX(rect), y, NSWidth(rect)/2 + .25, NSHeight(rect)));
    assert(dracula_glass_finish(1, 1, 2));
    assert(add.enabled && !add.accessibilityHidden);
    assert(![bar hitTest:target] && [bar hitTest:NSMakePoint(target.x + 1, target.y)]);
    beginBar();
    assert(dracula_glass_finish(1, 1, 2));
    assert(add == bar.buttons[1] && [bar hitTest:target]);
    [add performClick:nil];
    assert(dracula_glass_pop(1, 1) == 22);
    assert(!dracula_glass_pop(1, 1));
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        for (unsigned i = 0; i < 2; ++i) {
            windows[i] = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 600, 420)
                styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
            windows[i].releasedWhenClosed = NO;
            assert(!windows[i].visible);
            assert(dracula_glass_begin(i + 1, 1, TEXT("New project"), 1, 12, 16, 13, 18, 500));
            assert(dracula_glass_action(i + 1, 1, 0, 11, TEXT("Search"), TEXT("magnifyingglass"), 1));
            assert(dracula_glass_action(i + 1, 1, 1, 22, TEXT("新增"), TEXT("plus"), 1));
            assert(dracula_glass_finish(i + 1, 1, 2) == dracula_glass_material());
        }
        NSView *root = windows[0].contentView;
        DraculaGlassBar *bar = findBar(root, 1);
        assert(bar && bar != findBar(windows[1].contentView, 1));
        printf("material=%s count=%lu %s\n", NSStringFromClass(bar.surface.class).UTF8String,
            bar.buttons.count, NSStringFromRect(bar.frame).UTF8String);
        if (@available(macOS 26.0, *)) {
            if (!NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency) {
                assert([bar.surface isKindOfClass:NSClassFromString(@"NSGlassEffectView")]);
                assert([(id<DraculaGlassEffect>)bar.surface contentView] == bar.row);
            }
        }
        assert(fabs(NSMidX(bar.frame) - 300) <= 1 && NSMaxY(bar.frame) == 408);
        [root layoutSubtreeIfNeeded];
        NSButton *button = bar.buttons[1];
        assert([button.accessibilityLabel isEqualToString:@"新增"]);
        NSPoint target = [button convertPoint:NSMakePoint(NSMidX(button.bounds), NSMidY(button.bounds)) toView:root];
        NSView *hit = [root hitTest:target];
        assert(hit == button || [hit isDescendantOf:button]);
        [button performClick:nil];
        assert(!dracula_glass_pop(1, 2) && !dracula_glass_pop(2, 1));
        assert(dracula_glass_pop(1, 1) == 22 && !dracula_glass_pop(1, 1));
        overlays(bar, target);
        [windows[0] setContentSize:NSMakeSize(780, 530)];
        assert(fabs(NSMidX(bar.frame) - 390) <= 1 && NSMaxY(bar.frame) == 518);
        assert(bar.caption.font.pointSize == 13 && NSHeight(bar.caption.frame) == 18);
        assert(dracula_glass_begin(1, 1, TEXT("工作區"), 14, 20, 8, 14, 21, 400));
        assert(bar.caption.font.pointSize == 14 && bar.captionHeight == 21);
        assert(dracula_glass_action(1, 1, 0, 22, TEXT("Add"), TEXT("dracula.missing.symbol"), 0));
        assert(dracula_glass_finish(1, 1, 1) == dracula_glass_material());
        assert(button == bar.buttons.firstObject && !button.enabled && !button.image);
        assert([button.title isEqualToString:@"Add"]);
        assert(NSMaxX(bar.frame) == 772 && NSMinY(bar.frame) == 20);
        [bar updateMaterial:Vibrancy];
        assert([bar.surface isKindOfClass:NSVisualEffectView.class]);
        [bar updateMaterial:Opaque];
        assert(bar.surface.layer.backgroundColor);
        [windows[0] setContentSize:NSMakeSize(50, 100)];
        assert(bar.hidden);
        [windows[0] setContentSize:NSMakeSize(780, 530)];
        assert(!bar.hidden);
        dracula_glass_remove(1, 1);
        assert(!findBar(root, 1) && findBar(windows[1].contentView, 1));
        // Late mount when Blood has already installed both Metal passes.
        for (int i = 0; i < 2; ++i) {
            NSView *view = [[NSView alloc] initWithFrame:root.bounds];
            view.layer = [CAMetalLayer layer];
            view.wantsLayer = YES;
            [root addSubview:view];
        }
        beginBar();
        assert(dracula_glass_finish(1, 1, 2));
        assert(root.subviews.count == 3 && root.subviews[1] == findBar(root, 1));
        for (unsigned i = 0; i < 2; ++i) {
            assert(!windows[i].visible);
            [windows[i] close];
            windows[i] = nil;
        }
        puts("Native click, overlay routing, AX guard, isolation, ordering, resize, fallbacks and teardown passed.");
    }
    return 0;
}
