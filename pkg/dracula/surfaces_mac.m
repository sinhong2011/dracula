// AppKit paints material only. The transparent Metal view above this tree
// continues to own Blood's text, hit testing, focus and accessibility.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>
#include <stdint.h>

extern void *blood_mac_nswindow(uint64_t host);
extern uint32_t dracula_glass_material(void);

enum { LayerLiquid = 1, LayerFrost = 2, LayerSolid = 3 };
enum { SideGlass = 1, CalendarGlass, CardGlass, ButtonGlass, SelectedGlass };

// Use only public selectors, including when built with a pre-26 SDK.
@protocol DraculaRegionEffect
@property CGFloat cornerRadius;
@property (strong) NSColor *tintColor;
@end

static NSColor *layerColor(uint32_t rgb) {
    return [NSColor colorWithSRGBRed:((rgb >> 16) & 255) / 255.0
                              green:((rgb >> 8) & 255) / 255.0 blue:(rgb & 255) / 255.0 alpha:1];
}

@interface DraculaGlassRegion : NSView
@property (strong) NSView *surface;
@property uint32_t slot, material, kind, order, accent;
@property BOOL dark;
@property CGFloat radius;
@end

@implementation DraculaGlassRegion
- (NSView *)hitTest:(NSPoint)point { return nil; }
- (BOOL)isFlipped { return YES; }
- (BOOL)isAccessibilityElement { return NO; }

- (void)configure:(uint32_t)material kind:(uint32_t)kind dark:(BOOL)dark
           accent:(uint32_t)accent radius:(CGFloat)radius {
    BOOL replace = self.material != material;
    if (!replace && self.kind == kind && self.accent == accent &&
        self.dark == dark && self.radius == radius) return;
    if (replace) {
        [self.surface removeFromSuperview];
        if (material == LayerLiquid) {
            self.surface = [[NSClassFromString(@"NSGlassEffectView") alloc] initWithFrame:self.bounds];
        } else if (material == LayerFrost) {
            NSVisualEffectView *effect = [[NSVisualEffectView alloc] initWithFrame:self.bounds];
            effect.blendingMode = NSVisualEffectBlendingModeWithinWindow;
            effect.state = NSVisualEffectStateFollowsWindowActiveState;
            self.surface = effect;
        } else {
            self.surface = [[NSView alloc] initWithFrame:self.bounds];
        }
        self.surface.wantsLayer = YES;
        self.surface.accessibilityElement = NO;
        [self addSubview:self.surface];
    }
    self.kind = kind;
    self.material = material;
    self.radius = radius;
    self.accent = accent;
    self.dark = dark;
    NSColor *accentColor = layerColor(accent);
    BOOL selected = kind == SelectedGlass;
    if (material == LayerLiquid) {
        id<DraculaRegionEffect> glass = (id)self.surface;
        glass.cornerRadius = radius;
        if ([self.surface respondsToSelector:@selector(setTintColor:)]) {
            glass.tintColor = selected ? accentColor : nil;
        }
    } else {
        BOOL frost = material == LayerFrost;
        if (frost) {
            ((NSVisualEffectView *)self.surface).material = kind == SideGlass ?
                NSVisualEffectMaterialSidebar : NSVisualEffectMaterialPopover;
        }
        self.surface.layer.cornerRadius = radius;
        self.surface.layer.masksToBounds = YES;
        NSColor *base = [NSColor colorWithWhite:dark ? (kind == SideGlass ? 0.13 : 0.19) :
            (kind == SideGlass ? 0.93 : 1.0) alpha:frost ? 0.24 : 1.0];
        self.surface.layer.backgroundColor = (selected ? accentColor : base).CGColor;
    }
}
@end

@interface DraculaGlassLayers : NSView
@property (strong) NSMutableDictionary<NSNumber *, DraculaGlassRegion *> *regions;
@property (strong) CAGradientLayer *background;
@property uint32_t canvas, accent, material, count;
@property BOOL wash, dark, updating;
@end

@implementation DraculaGlassLayers
- (NSView *)hitTest:(NSPoint)point { return nil; }
- (BOOL)isFlipped { return YES; }
- (BOOL)isAccessibilityElement { return NO; }

- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _regions = [NSMutableDictionary new];
        self.wantsLayer = YES;
        self.layer.masksToBounds = YES;
        self.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        _background = [CAGradientLayer layer];
        _background.frame = self.bounds;
        _background.autoresizingMask = kCALayerWidthSizable | kCALayerHeightSizable;
        _background.startPoint = CGPointMake(0, 0);
        _background.endPoint = CGPointMake(1, 1);
        [self.layer insertSublayer:_background atIndex:0];
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(settingsChanged:)
            name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil];
    }
    return self;
}

- (void)settingsChanged:(NSNotification *)note {
    uint32_t material = dracula_glass_material();
    if (self.material == material) return;
    for (DraculaGlassRegion *region in self.regions.objectEnumerator) {
        NSRect rect = region.surface.frame;
        [region configure:material kind:region.kind dark:self.dark accent:self.accent radius:region.radius];
        region.surface.frame = rect;
    }
    [self apply:material dark:self.dark canvas:self.canvas accent:self.accent wash:self.wash];
}

- (void)apply:(uint32_t)material dark:(BOOL)dark canvas:(uint32_t)canvas accent:(uint32_t)accent wash:(BOOL)wash {
    if (self.material == material && self.dark == dark && self.canvas == canvas &&
        self.accent == accent && self.wash == wash) return;
    self.material = material;
    self.dark = dark;
    self.canvas = canvas;
    self.accent = accent;
    self.wash = wash;
    self.appearance = [NSAppearance appearanceNamed:dark ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua];
    // An optional theme wash gives the system glass color to refract. Hosts
    // that own a background can leave the entire backing layer transparent.
    NSColor *base = layerColor(canvas);
    NSColor *tint = layerColor(accent);
    CGFloat mix = material == LayerSolid ? 0 : (dark ? 0.18 : 0.21);
    NSColor *first = [base blendedColorWithFraction:mix ofColor:tint];
    NSColor *last = [base blendedColorWithFraction:mix * 0.48 ofColor:tint];
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    self.background.hidden = !wash;
    self.background.colors = @[(id)first.CGColor, (id)base.CGColor, (id)last.CGColor];
    [CATransaction commit];
}
@end

static NSView *layerRoot(uint64_t host) {
    if (!host || ![NSThread isMainThread]) return nil;
    NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
    return window.contentView;
}

static DraculaGlassLayers *layerGroup(NSView *root) {
    for (NSView *v in root.subviews) {
        if ([v isKindOfClass:DraculaGlassLayers.class]) return (DraculaGlassLayers *)v;
    }
    return nil;
}

void dracula_glass_layers_clear(uint64_t host) {
    @autoreleasepool { [layerGroup(layerRoot(host)) removeFromSuperview]; }
}

uint32_t dracula_glass_layers_begin(uint64_t host, uint32_t dark, uint32_t canvas,
        uint32_t accent, uint32_t wash) {
    @autoreleasepool {
        NSView *root = layerRoot(host);
        if (!root) return 0;
        NSView *metal = nil;
        for (NSView *view in root.subviews) {
            if ([view.layer isKindOfClass:CAMetalLayer.class]) { metal = view; break; }
        }
        DraculaGlassLayers *group = layerGroup(root);
        if (!metal) { [group removeFromSuperview]; return 0; }
        if (!group) {
            group = [[DraculaGlassLayers alloc] initWithFrame:root.bounds];
            [root addSubview:group positioned:NSWindowBelow relativeTo:metal];
        }
        if (!NSEqualRects(group.frame, root.bounds)) group.frame = root.bounds;
        [group apply:dracula_glass_material() dark:dark != 0 canvas:canvas accent:accent wash:wash != 0];
        group.updating = YES;
        group.count = 0;
        for (DraculaGlassRegion *r in group.regions.objectEnumerator) r.order = 0;
        return group.material;
    }
}

uint32_t dracula_glass_layer(uint64_t host, uint32_t slot, uint32_t kind, float x, float y,
        float w, float h, float cx, float cy, float cw, float ch, float radius) {
    @autoreleasepool {
        DraculaGlassLayers *group = layerGroup(layerRoot(host));
        if (!group.updating || !slot || kind < SideGlass || kind > SelectedGlass ||
            !isfinite(x) || !isfinite(y) || !isfinite(w) || !isfinite(h) ||
            !isfinite(cx) || !isfinite(cy) || !isfinite(cw) || !isfinite(ch) ||
            !isfinite(radius) || radius < 0 || w <= 0 || h <= 0 || cw <= 0 || ch <= 0) return 0;
        NSRect frame = NSMakeRect(x, y, w, h);
        NSRect clip = NSIntersectionRect(group.bounds, NSIntersectionRect(frame, NSMakeRect(cx, cy, cw, ch)));
        if (NSIsEmptyRect(clip)) return 1;
        DraculaGlassRegion *r = group.regions[@(slot)];
        if (r.order) return 0; // two live nodes cannot share a slot
        if (!r) {
            r = [[DraculaGlassRegion alloc] initWithFrame:clip];
            r.slot = slot;
            r.wantsLayer = YES;
            group.regions[@(slot)] = r;
            [group addSubview:r];
        }
        r.order = ++group.count;
        // Clip a full-sized material at the viewport edge. Re-rounding the
        // visible fraction would make the corners slide while scrolling.
        if (!NSEqualRects(r.frame, clip)) r.frame = clip;
        r.layer.masksToBounds = !NSEqualRects(frame, clip);
        [r configure:group.material kind:kind dark:group.dark accent:group.accent
              radius:MIN(radius, MIN(w,h) * 0.5)];
        NSRect local = NSOffsetRect(frame, -clip.origin.x, -clip.origin.y);
        if (!NSEqualRects(r.surface.frame, local)) r.surface.frame = local;
        return 1;
    }
}

static NSComparisonResult compareGlassRegions(NSView *a, NSView *b, void *context) {
    (void)context;
    uint32_t left = ((DraculaGlassRegion *)a).order, right = ((DraculaGlassRegion *)b).order;
    return left == right ? NSOrderedSame : left < right ? NSOrderedAscending : NSOrderedDescending;
}

uint32_t dracula_glass_layers_end(uint64_t host) {
    @autoreleasepool {
        DraculaGlassLayers *group = layerGroup(layerRoot(host));
        if (!group.updating) return 0;
        group.updating = NO;
        BOOL sort = NO;
        uint32_t last = 0;
        for (DraculaGlassRegion *region in group.subviews) {
            if (!region.order) {
                [group.regions removeObjectForKey:@(region.slot)];
                [region removeFromSuperview];
            } else {
                if (region.order < last) sort = YES;
                last = region.order;
            }
        }
        if (sort) [group sortSubviewsUsingFunction:compareGlassRegions context:NULL];
        return group.material;
    }
}
