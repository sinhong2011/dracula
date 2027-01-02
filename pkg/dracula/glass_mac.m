// AppKit siblings above Blood's Metal view. The content view owns the bars,
// so no NSWindow, host pointer or callback outlives its window.
#import <AppKit/AppKit.h>
#import <QuartzCore/QuartzCore.h>
#include <math.h>
#include <stdint.h>

extern void *blood_mac_nswindow(uint64_t host);

// Avoid a macOS 26 SDK or deployment target requirement.
@protocol DraculaGlassEffect
@property (strong) NSView *contentView;
@property CGFloat cornerRadius;
@property BOOL effectIsInteractive;
@end

enum { Liquid = 1, Vibrancy = 2, Opaque = 3, MaxActions = 8, MaxEvents = 32 };
static const CGFloat BarHeight = 40;

uint32_t dracula_glass_material(void) {
    @autoreleasepool {
        if (![NSThread isMainThread]) return 0;
        if (NSWorkspace.sharedWorkspace.accessibilityDisplayShouldReduceTransparency) return Opaque;
        if (@available(macOS 26.0, *)) {
            Class cls = NSClassFromString(@"NSGlassEffectView");
            if ([cls isSubclassOfClass:NSView.class] &&
                [cls instancesRespondToSelector:@selector(setContentView:)] &&
                [cls instancesRespondToSelector:@selector(setCornerRadius:)]) return Liquid;
        }
        return Vibrancy;
    }
}

@interface DraculaGlassBar : NSView
@property uint32_t slot, material, placement;
@property CGFloat inset, margin, captionHeight;
@property uint32_t captionWeight, enabledMask;
@property (strong) NSView *surface, *row;
@property (strong) NSTextField *caption;
@property (strong) NSMutableArray<NSButton *> *buttons;
@property (strong) NSMutableArray<NSNumber *> *events;
@property (strong) NSMutableArray<NSValue *> *covers, *pending;
@property BOOL blocked;
@end

@implementation DraculaGlassBar

- (instancetype)initWithFrame:(NSRect)frame {
    if ((self = [super initWithFrame:frame])) {
        _buttons = [NSMutableArray new];
        _events = [NSMutableArray new];
        _covers = [NSMutableArray new];
        _pending = [NSMutableArray new];
        _row = [[NSView alloc] initWithFrame:self.bounds];
        _row.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
        _caption = [NSTextField labelWithString:@""];
        _caption.lineBreakMode = NSLineBreakByTruncatingTail;
        _caption.maximumNumberOfLines = 1;
        [_row addSubview:_caption];
        [NSWorkspace.sharedWorkspace.notificationCenter addObserver:self selector:@selector(settingsChanged:)
            name:NSWorkspaceAccessibilityDisplayOptionsDidChangeNotification object:nil];
    }
    return self;
}

- (void)settingsChanged:(NSNotification *)note {
    [self updateMaterial:dracula_glass_material()];
}

- (void)updateMaterial:(uint32_t)material {
    if (self.material == material) return;
    [self.row removeFromSuperview];
    [self.surface removeFromSuperview];
    NSView *surface;
    if (material == Liquid) {
        NSView<DraculaGlassEffect> *glass = [[NSClassFromString(@"NSGlassEffectView") alloc] initWithFrame:self.bounds];
        glass.cornerRadius = BarHeight / 2;
        glass.contentView = self.row;
        surface = glass;
    } else {
        if (material == Vibrancy) {
            NSVisualEffectView *frost = [[NSVisualEffectView alloc] initWithFrame:self.bounds];
            frost.material = NSVisualEffectMaterialPopover;
            frost.blendingMode = NSVisualEffectBlendingModeWithinWindow;
            frost.state = NSVisualEffectStateFollowsWindowActiveState;
            surface = frost;
        } else {
            surface = [[NSView alloc] initWithFrame:self.bounds];
        }
        surface.wantsLayer = YES;
        surface.layer.cornerRadius = BarHeight / 2;
        surface.layer.masksToBounds = YES;
        [surface addSubview:self.row];
    }
    surface.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    self.surface = surface;
    self.material = material;
    [self addSubview:surface];
    [self applyStyle];
}

- (void)applyStyle {
    if (self.material == Opaque) {
        self.surface.layer.backgroundColor = ((self.placement & 8) ?
            [NSColor colorWithWhite:0.17 alpha:1] : NSColor.whiteColor).CGColor;
    }
    if (self.material == Liquid && [self.surface respondsToSelector:@selector(setEffectIsInteractive:)]) {
        ((id<DraculaGlassEffect>)self.surface).effectIsInteractive = !self.blocked && self.buttons.count > 0;
    }
}

- (void)pressed:(NSButton *)sender {
    if (!self.blocked && sender.enabled && self.events.count < MaxEvents) [self.events addObject:@(sender.tag)];
}

// Blood coordinates start at the top left. AppKit hitTest: takes a point
// in the superview. Keep both in points, never Retina backing pixels.
- (NSRect)inRoot:(NSRect)r {
    NSView *root = self.superview;
    r.origin.x += NSMinX(root.bounds);
    r.origin.y = root.flipped ? NSMinY(root.bounds) + r.origin.y : NSMaxY(root.bounds) - NSMaxY(r);
    return r;
}

- (NSView *)hitTest:(NSPoint)point {
    if (self.blocked) return nil;
    for (NSValue *value in self.covers) {
        if (NSMouseInRect(point, [self inRoot:value.rectValue], self.superview.flipped)) return nil;
    }
    return [super hitTest:point];
}

- (BOOL)coversRect:(NSRect)rect {
    for (NSValue *value in self.covers) {
        if (NSContainsRect([self inRoot:value.rectValue], rect)) return YES;
    }
    return NO;
}

// The upper Metal view handles pointer events over the popup. AppKit
// keyboard and accessibility presses can bypass that view entirely.
- (void)guardActions {
    self.blocked = [self coversRect:self.frame];
    if (self.accessibilityHidden != self.blocked) self.accessibilityHidden = self.blocked;
    if (self.blocked) [self.events removeAllObjects];
    NSUInteger i = 0;
    for (NSButton *b in self.buttons) {
        BOOL covered = self.blocked || (self.covers.count &&
            [self coversRect:[b convertRect:b.bounds toView:self.superview]]);
        BOOL enabled = !covered && (self.enabledMask & (1u << i));
        if (!enabled && self.window.firstResponder == b) {
            NSView *canvas = nil;
            for (NSView *view in self.superview.subviews) {
                if ([view.layer isKindOfClass:CAMetalLayer.class]) { canvas = view; break; }
            }
            if (![self.window makeFirstResponder:canvas]) [self.window makeFirstResponder:nil];
        }
        if (b.enabled != enabled) b.enabled = enabled;
        if (b.accessibilityHidden != covered) b.accessibilityHidden = covered;
        if (!enabled && self.events.count) [self.events removeObject:@(b.tag)];
        ++i;
    }
}

// Keep the same NSButton for the same action, even if localization or a
// reordered toolbar changes its width or position.
- (BOOL)put:(uint32_t)index action:(uint32_t)action label:(NSString *)label
      symbol:(NSString *)symbol enabled:(BOOL)enabled {
    if (index >= MaxActions || index > self.buttons.count) return NO;
    NSButton *button = nil;
    for (NSUInteger i = 0; i < self.buttons.count; i++) {
        if (self.buttons[i].tag != action) continue;
        if (i < index) return NO;
        button = self.buttons[i];
        if (i != index) [self.buttons exchangeObjectAtIndex:i withObjectAtIndex:index];
        break;
    }
    if (!button) {
        button = [NSButton buttonWithTitle:@"" target:self action:@selector(pressed:)];
        button.tag = action;
        button.bezelStyle = NSBezelStyleRecessed;
        button.showsBorderOnlyWhileMouseInside = YES;
        button.lineBreakMode = NSLineBreakByTruncatingTail;
        [self.buttons insertObject:button atIndex:index];
        [self.row addSubview:button];
    }
    if (![button.toolTip isEqualToString:label] || ![button.identifier isEqualToString:symbol]) {
        NSImage *icon = nil;
        if (@available(macOS 11.0, *)) {
            if (symbol.length) icon = [NSImage imageWithSystemSymbolName:symbol accessibilityDescription:label];
        }
        button.identifier = symbol;
        button.toolTip = label;
        button.accessibilityLabel = label;
        button.title = icon ? @"" : label;
        button.image = icon;
        button.imagePosition = icon ? NSImageOnly : NSNoImage;
    }
    if (enabled) self.enabledMask |= 1u << index;
    return YES;
}

// Coordinates are in AppKit points. Clamp the title first and fall back to
// the Blood controls if not even the actions can be safely placed.
- (BOOL)place {
    NSView *root = self.superview;
    NSRect bounds = root.bounds;
    CGFloat room = NSWidth(bounds) - 2 * self.margin;
    CGFloat controls = 0;
    for (NSButton *b in self.buttons) {
        controls += b.image ? 32 : MIN(180, MAX(40, ceil(b.fittingSize.width) + 4));
    }
    BOOL title = self.caption.stringValue.length != 0;
    CGFloat padding = title ? (self.buttons.count ? 30 : 32) : 8;
    if (room < controls + padding + (title ? 20 : 0) || NSHeight(bounds) < BarHeight + self.inset) {
        self.hidden = YES;
        return NO;
    }
    CGFloat textWidth = title ? MIN(room - controls - padding, ceil(self.caption.intrinsicContentSize.width)) : 0;
    CGFloat w = controls + padding + textWidth;
    uint32_t align = self.placement & 3;
    if (self.userInterfaceLayoutDirection == NSUserInterfaceLayoutDirectionRightToLeft) align = 2 - align;
    CGFloat x = align == 0 ? NSMinX(bounds) + self.margin : align == 2 ?
        NSMaxX(bounds) - self.margin - w : NSMidX(bounds) - w / 2;
    BOOL top = !(self.placement & 4);
    CGFloat y = top == root.isFlipped ? NSMinY(bounds) + self.inset : NSMaxY(bounds) - self.inset - BarHeight;
    NSRect frame = NSMakeRect(round(x), round(y), w, BarHeight);
    if (!NSEqualRects(frame, self.frame)) self.frame = frame;
    self.row.frame = NSMakeRect(0, 0, w, BarHeight);
    self.caption.hidden = !title;
    self.caption.frame = NSMakeRect(16, (BarHeight - self.captionHeight) / 2, textWidth, self.captionHeight);
    CGFloat cursor = w - 4 - controls;
    for (NSButton *b in self.buttons) {
        CGFloat width = b.image ? 32 : MIN(180, MAX(40, ceil(b.fittingSize.width) + 4));
        b.frame = NSMakeRect(cursor, 4, width, 32);
        cursor += width;
    }
    [self guardActions];
    self.hidden = NO;
    return YES;
}

- (void)resizeWithOldSuperviewSize:(NSSize)oldSize {
    [self place];
}
@end

static NSView *rootFor(uint64_t host) {
    if (!host || ![NSThread isMainThread]) return nil;
    NSWindow *window = (__bridge NSWindow *)blood_mac_nswindow(host);
    return window.contentView;
}

static DraculaGlassBar *findBar(NSView *root, uint32_t slot) {
    for (NSView *v in root.subviews) {
        if ([v isKindOfClass:DraculaGlassBar.class] && ((DraculaGlassBar *)v).slot == slot)
            return (DraculaGlassBar *)v;
    }
    return nil;
}

static NSString *stringFor(const uint8_t *bytes, uint64_t length, uint64_t limit) {
    if (!length) return @"";
    if (!bytes || length > limit) return nil;
    return [[NSString alloc] initWithBytes:bytes length:length encoding:NSUTF8StringEncoding];
}

uint32_t dracula_glass_begin(uint64_t host, uint32_t slot, const uint8_t *title,
        uint64_t length, uint32_t layout, float inset, float margin,
        float size, float pitch, uint32_t weight) {
    @autoreleasepool {
        NSView *root = rootFor(host);
        NSString *text = stringFor(title, length, 4096);
        if (!root || !text || !slot || (layout & 3) == 3 || layout >= 16 ||
            !isfinite(size) || !isfinite(pitch) || size <= 0 || pitch < size || pitch > BarHeight ||
            !isfinite(inset) || !isfinite(margin) || inset < 0 || margin < 0) return 0;
        DraculaGlassBar *bar = findBar(root, slot);
        if (!bar) {
            bar = [[DraculaGlassBar alloc] initWithFrame:NSMakeRect(0, 0, 40, BarHeight)];
            bar.slot = slot;
            // A toolbar may first mount while a popup is already open.
            // Keep it between the Blood canvas and the overlay pass.
            NSView *overlay = nil;
            BOOL canvas = NO;
            for (NSView *v in root.subviews) {
                if (![v.layer isKindOfClass:CAMetalLayer.class]) continue;
                if (canvas) { overlay = v; break; }
                canvas = YES;
            }
            if (overlay) [root addSubview:bar positioned:NSWindowBelow relativeTo:overlay];
            else [root addSubview:bar];
        }
        bar.enabledMask = 0;
        [bar.pending removeAllObjects];
        if (bar.caption.font.pointSize != size || bar.captionWeight != weight) {
            NSFontWeight face = weight >= 600 ? NSFontWeightSemibold :
                (weight >= 500 ? NSFontWeightMedium : NSFontWeightRegular);
            bar.caption.font = [NSFont systemFontOfSize:size weight:face];
            bar.captionWeight = weight;
        }
        bar.captionHeight = pitch;
        bar.placement = layout;
        bar.inset = inset;
        bar.margin = margin;
        NSAppearanceName name = layout & 8 ? NSAppearanceNameDarkAqua : NSAppearanceNameAqua;
        if (![bar.appearance.name isEqualToString:name]) bar.appearance = [NSAppearance appearanceNamed:name];
        if (![bar.caption.stringValue isEqualToString:text]) bar.caption.stringValue = text;
        [bar updateMaterial:dracula_glass_material()];
        return 1;
    }
}

uint32_t dracula_glass_action(uint64_t host, uint32_t slot, uint32_t index, uint32_t action,
        const uint8_t *label, uint64_t length, const uint8_t *symbol, uint64_t symbolLength, uint32_t flags) {
    @autoreleasepool {
        DraculaGlassBar *bar = findBar(rootFor(host), slot);
        NSString *name = stringFor(label, length, 1024);
        NSString *icon = stringFor(symbol, symbolLength, 256);
        if (!bar || !name.length || !icon || !action) return 0;
        return [bar put:index action:action label:name symbol:icon enabled:flags != 0];
    }
}

uint32_t dracula_glass_block(uint64_t host, uint32_t slot, float x, float y, float w, float h) {
    @autoreleasepool {
        DraculaGlassBar *bar = findBar(rootFor(host), slot);
        if (!bar || !isfinite(x) || !isfinite(y) || !isfinite(w) || !isfinite(h) || w <= 0 || h <= 0)
            return 0;
        [bar.pending addObject:[NSValue valueWithRect:NSMakeRect(x, y, w, h)]];
        return 1;
    }
}

uint32_t dracula_glass_finish(uint64_t host, uint32_t slot, uint32_t count) {
    @autoreleasepool {
        DraculaGlassBar *bar = findBar(rootFor(host), slot);
        if (!bar || count > bar.buttons.count || (!count && !bar.caption.stringValue.length)) return 0;
        while (bar.buttons.count > count) {
            [bar.buttons.lastObject removeFromSuperview];
            [bar.buttons removeLastObject];
        }
        NSMutableArray *last = bar.covers;
        bar.covers = bar.pending;
        bar.pending = last;
        if (![bar place]) return 0;
        [bar applyStyle];
        return bar.material;
    }
}

uint32_t dracula_glass_pop(uint64_t host, uint32_t slot) {
    @autoreleasepool {
        DraculaGlassBar *bar = findBar(rootFor(host), slot);
        if (!bar.events.count) return 0;
        uint32_t event = bar.events.firstObject.unsignedIntValue;
        [bar.events removeObjectAtIndex:0];
        return event;
    }
}

void dracula_glass_remove(uint64_t host, uint32_t slot) {
    @autoreleasepool {
        [findBar(rootFor(host), slot) removeFromSuperview];
    }
}
