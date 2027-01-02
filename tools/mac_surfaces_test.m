// clang -fobjc-arc -std=c23 -Wall -Wextra -Werror -framework AppKit -framework QuartzCore tools/mac_surfaces_test.m -o /tmp/mac-surfaces-test
// Both windows stay off screen. Exercise the real material first, then simulate
// Reduce Transparency in this process without changing the user's preferences.
#import "../pkg/dracula/glass_mac.m"
#include <assert.h>
#include <stdio.h>

static uint32_t forcedMaterial;
static uint32_t fixtureMaterial(void) {
    return forcedMaterial ? forcedMaterial : dracula_glass_material();
}

#define dracula_glass_material fixtureMaterial
#import "../pkg/dracula/surfaces_mac.m"
#undef dracula_glass_material

static NSWindow *windows[2];

void *blood_mac_nswindow(uint64_t host) {
    return host && host <= 2 ? (__bridge void *)windows[host - 1] : NULL;
}

static NSView *openHost(uint64_t host) {
    NSWindow *w = [[NSWindow alloc] initWithContentRect:NSMakeRect(0, 0, 600, 420)
        styleMask:NSWindowStyleMaskBorderless backing:NSBackingStoreBuffered defer:NO];
    w.releasedWhenClosed = NO;
    windows[host - 1] = w;
    NSView *metal = [[NSView alloc] initWithFrame:w.contentView.bounds];
    metal.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    metal.layer = [CAMetalLayer layer];
    metal.wantsLayer = YES;
    [w.contentView addSubview:metal];
    assert(!w.visible && [metal.layer isKindOfClass:CAMetalLayer.class]);
    return metal;
}

static DraculaGlassLayers *hostLayers(NSView *root) {
    DraculaGlassLayers *result = nil;
    for (NSView *v in root.subviews) {
        if (![v isKindOfClass:DraculaGlassLayers.class]) continue;
        assert(!result);
        result = (DraculaGlassLayers *)v;
    }
    return result;
}

static DraculaGlassRegion *regionForSlot(DraculaGlassLayers *layers, uint32_t slot) {
    DraculaGlassRegion *result = nil;
    for (NSView *v in layers.subviews) {
        if (![v isKindOfClass:DraculaGlassRegion.class]) continue;
        DraculaGlassRegion *r = (DraculaGlassRegion *)v;
        if (r.slot != slot) continue;
        assert(!result && r.surface && [r.surface isDescendantOf:r]);
        result = r;
    }
    return result;
}

// Compare in Blood's top-left coordinates even when the clip and material
// views have different flippedness.
static NSRect inHost(NSView *root, NSView *view) {
    NSRect r = [root convertRect:view.bounds fromView:view];
    if (!root.flipped) r.origin.y = NSHeight(root.bounds) - NSMaxY(r);
    return r;
}

static void beginFrame(uint64_t host) {
    assert(dracula_glass_layers_begin(host, 1, 0x141417, 0xc4abff, host == 1) == fixtureMaterial());
}

static void putLayer(uint64_t host, uint32_t slot, uint32_t kind, NSRect frame, NSRect clip) {
    assert(dracula_glass_layer(host, slot, kind, NSMinX(frame), NSMinY(frame), NSWidth(frame), NSHeight(frame),
        NSMinX(clip), NSMinY(clip), NSWidth(clip), NSHeight(clip), 16) == 1);
}

static void endFrame(uint64_t host) {
    assert(dracula_glass_layers_end(host) == fixtureMaterial());
    [windows[host - 1].contentView layoutSubtreeIfNeeded];
}

int main(void) {
    @autoreleasepool {
        [NSApplication sharedApplication];
        NSView *metal = openHost(1);
        NSView *otherMetal = openHost(2);
        NSView *root = windows[0].contentView;
        NSView *otherRoot = windows[1].contentView;
        assert(!dracula_glass_layers_begin(0, 0, 0, 0, 0));
        assert(!dracula_glass_layers_end(99));
        dracula_glass_layers_clear(99);

        // A native toolbar and a material region can use the same numeric ID.
        assert(dracula_glass_begin(1, 11, (const uint8_t *)"Planner", 7, 1, 12, 16, 13, 18, 500));
        assert(dracula_glass_finish(1, 11, 0) == dracula_glass_material());
        DraculaGlassBar *bar = findBar(root, 11);
        NSRect sidebar = NSMakeRect(20, 70, 150, 320);
        NSRect calendar = NSMakeRect(185, 70, 390, 210);
        NSRect card = NSMakeRect(185, 300, 390, 130);
        NSRect visible = NSMakeRect(185, 300, 390, 100);
        NSRect button = NSMakeRect(210, 325, 128, 36);
        NSRect selected = NSMakeRect(355, 325, 144, 36);
        beginFrame(1);
        putLayer(1, 11, 1, sidebar, sidebar);
        assert(!dracula_glass_layer(1, 11, 1, 20, 70, 150, 320, 20, 70, 150, 320, 16));
        putLayer(1, 12, 2, calendar, calendar);
        putLayer(1, 13, 3, card, visible);
        putLayer(1, 14, 4, button, button);
        putLayer(1, 15, 5, selected, selected);
        endFrame(1);

        DraculaGlassLayers *layers = hostLayers(root);
        assert(layers && bar && !layers.background.hidden && NSEqualRects(layers.frame, root.bounds));
        assert(!dracula_glass_layers_end(1));
        assert([root.subviews indexOfObject:layers] < [root.subviews indexOfObject:metal]);
        assert([root.subviews indexOfObject:metal] < [root.subviews indexOfObject:bar]);
        DraculaGlassRegion *panel = regionForSlot(layers, 11);
        DraculaGlassRegion *row = regionForSlot(layers, 13);
        assert(panel && row && regionForSlot(layers, 12));
        assert(row.layer.masksToBounds && !panel.layer.masksToBounds);
        if (fixtureMaterial() == Liquid) {
            Class glass = NSClassFromString(@"NSGlassEffectView");
            assert([row.surface isKindOfClass:glass]);
            assert([regionForSlot(layers, 14).surface isKindOfClass:glass]);
        }
        assert(NSEqualRects(inHost(root, panel), sidebar));
        assert(NSEqualRects(inHost(root, row), visible));
        assert(NSEqualRects(inHost(root, row.surface), card));
        for (uint32_t slot = 14; slot <= 15; ++slot) {
            DraculaGlassRegion *r = regionForSlot(layers, slot);
            assert(r && [layers.subviews indexOfObject:row] < [layers.subviews indexOfObject:r]);
            NSPoint pt = NSMakePoint(NSMidX(r.bounds), NSMidY(r.bounds));
            assert(![r hitTest:[r convertPoint:pt toView:r.superview]]);
            assert(![layers hitTest:[r convertPoint:pt toView:root]]);
            assert([root hitTest:[r convertPoint:pt toView:root.superview]] == metal);
        }
        printf("material=%u card=%s button=%s\n", fixtureMaterial(),
            NSStringFromClass(row.surface.class).UTF8String,
            NSStringFromClass(regionForSlot(layers, 14).surface.class).UTF8String);

        beginFrame(2);
        putLayer(2, 11, 1, sidebar, sidebar);
        endFrame(2);
        DraculaGlassLayers *otherLayers = hostLayers(otherRoot);
        DraculaGlassRegion *otherPanel = regionForSlot(otherLayers, 11);
        assert(otherLayers && otherLayers.background.hidden && otherLayers != layers);
        assert(otherPanel && otherPanel != panel);

        // Move the clip in from all four edges. The existing surface must
        // keep its original outline and move relative to its clipping view.
        NSView *surface = row.surface;
        [windows[0] setContentSize:NSMakeSize(800, 560)];
        card = NSMakeRect(150, 36, 460, 180);
        visible = NSMakeRect(166, 54, 416, 140);
        beginFrame(1);
        putLayer(1, 13, 3, card, visible);
        putLayer(1, 11, 1, sidebar, sidebar);
        NSRect offscreen = NSMakeRect(810, 0, 80, 40);
        putLayer(1, 14, 4, offscreen, offscreen);
        endFrame(1);
        assert(hostLayers(root) == layers && NSEqualRects(layers.frame, root.bounds));
        assert(regionForSlot(layers, 13) == row && row.surface == surface);
        assert(regionForSlot(layers, 11) == panel);
        assert([layers.subviews indexOfObject:row] < [layers.subviews indexOfObject:panel]);
        assert(NSEqualRects(inHost(root, row), visible));
        assert(NSEqualRects(inHost(root, row.surface), card));
        assert(!regionForSlot(layers, 12) && !regionForSlot(layers, 14) && !regionForSlot(layers, 15));
        assert(regionForSlot(otherLayers, 11) == otherPanel);

        // Changing an accessibility preference must not depend on another
        // application frame or disturb the scrolled material's position.
        forcedMaterial = Opaque;
        [layers settingsChanged:nil];
        assert(row.material == Opaque && row.surface.layer.backgroundColor);
        assert(CGColorGetAlpha(row.surface.layer.backgroundColor) == 1);
        assert(NSEqualRects(inHost(root, row.surface), card));
        forcedMaterial = Vibrancy;
        [layers settingsChanged:nil];
        assert([row.surface isKindOfClass:NSVisualEffectView.class]);
        assert(((NSVisualEffectView *)panel.surface).material == NSVisualEffectMaterialSidebar);
        assert(NSEqualRects(inHost(root, row.surface), card));
        forcedMaterial = 0;
        [layers settingsChanged:nil];
        assert(row.material == dracula_glass_material());
        dracula_glass_layers_clear(1);
        dracula_glass_layers_clear(1);
        assert(!hostLayers(root) && metal.superview == root && findBar(root, 11) == bar);
        assert(hostLayers(otherRoot) == otherLayers && regionForSlot(otherLayers, 11) == otherPanel);
        [otherMetal removeFromSuperview];
        assert(!dracula_glass_layers_begin(2, 0, 0, 0, 0));
        assert(!hostLayers(otherRoot));
        dracula_glass_remove(1, 11);
        for (unsigned i = 0; i < 2; ++i) {
            assert(!windows[i].visible);
            [windows[i] close];
            windows[i] = nil;
        }
        puts("Native surface stacking, hit testing, clipping, resizing, reuse, fallback and teardown passed.");
    }
    return 0;
}
