// AppKit owns the view and the event loop. Each child uses the caller's
// DraculaView until removal or window close, whichever happens first.
#import <AppKit/AppKit.h>
#import <CoreGraphics/CoreGraphics.h>
#include "dracula_internal.h"
#include <string.h>

static uint32_t modifiers(NSEvent *event) {
    NSEventModifierFlags flags = event.modifierFlags;
    return ((flags & NSEventModifierFlagCommand) ? D_CMD : 0) |
           ((flags & NSEventModifierFlagShift) ? D_SHIFT : 0) |
           ((flags & NSEventModifierFlagOption) ? D_OPT : 0) |
           ((flags & NSEventModifierFlagControl) ? D_CTRL : 0);
}

// NSEventPhase is a bit mask. Blood uses a 3-bit code for each phase.
static uint32_t wheelPhase(NSEventPhase phase) {
    if (phase & NSEventPhaseCancelled) return 6;
    if (phase & NSEventPhaseEnded) return 5;
    if (phase & NSEventPhaseBegan) return 2;
    if (phase & NSEventPhaseChanged) return 3;
    if (phase & NSEventPhaseStationary) return 4;
    if (phase & NSEventPhaseMayBegin) return 1;
    return 0;
}

static uint32_t namedKey(unsigned short code) {
    switch (code) {
        case 48: return D_TAB;
        case 36: case 76: return D_ENTER;
        case 53: return D_ESCAPE;
        case 51: return D_BACKSPACE;
        case 49: return D_SPACE;
        case 117: return D_DELETE;
        case 115: return D_HOME;
        case 119: return D_END;
        case 116: return D_PAGEUP;
        case 121: return D_PAGEDOWN;
        case 123: return D_LEFT;
        case 124: return D_RIGHT;
        case 125: return D_DOWN_KEY;
        case 126: return D_UP_KEY;
        default: return 0;
    }
}

static NSString *plainText(id value) {
    if ([value isKindOfClass:NSAttributedString.class]) value = [value string];
    if (![value isKindOfClass:NSString.class]) return nil;
    // The native adapter accepts a bounded C string. Reject the whole
    // insertion if it would lose bytes in that representation.
    NSString *text = value;
    NSUInteger size = [text lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    if (size >= DRACULA_BUFFER || (!size && text.length)) return nil;
    const char *utf8 = text.UTF8String;
    return utf8 && !memchr(utf8, 0, size) ? text : nil;
}

@interface DraculaHostedView : NSView <NSTextInputClient> {
    NSTrackingArea *_tracking;
    NSTimer *_animation;
    NSString *_marked;
    NSRange _selection;
    NSPoint _pointer;
}
@property(nonatomic, assign) DraculaView *owner;
@end

@implementation DraculaHostedView
- (BOOL)isFlipped { return YES; }
- (BOOL)acceptsFirstResponder { return _owner != NULL; }
- (BOOL)acceptsFirstMouse:(NSEvent *)event { return YES; }

- (void)stopAnimation {
    [_animation invalidate];
    _animation = nil;
}

- (void)retire {
    if (!_owner) return;
    [self stopAnimation];
    [NSNotificationCenter.defaultCenter removeObserver:self];
    DraculaView *old = _owner;
    _owner = NULL;
    dracula_unmounted(old);
}

- (void)dealloc { [self retire]; }

- (void)viewWillMoveToSuperview:(NSView *)newParent {
    if (!newParent) [self retire];
    [super viewWillMoveToSuperview:newParent];
}

- (void)hostClosing:(NSNotification *)notification {
    [self retire];
    [self removeFromSuperview];
}

- (void)viewWillMoveToWindow:(NSWindow *)newWindow {
    [NSNotificationCenter.defaultCenter removeObserver:self name:NSWindowWillCloseNotification object:self.window];
    if (newWindow && _owner) {
        [NSNotificationCenter.defaultCenter addObserver:self selector:@selector(hostClosing:)
                                                  name:NSWindowWillCloseNotification object:newWindow];
    } else if (self.window) {
        [self retire];
    }
    [super viewWillMoveToWindow:newWindow];
}

- (void)viewDidHide { [super viewDidHide]; [self stopAnimation]; }
- (void)viewDidUnhide { [super viewDidUnhide]; self.needsDisplay = YES; }
- (void)viewDidChangeBackingProperties { [super viewDidChangeBackingProperties]; self.needsDisplay = YES; }
- (void)setFrameSize:(NSSize)size { [super setFrameSize:size]; self.needsDisplay = YES; }

- (void)drawRect:(NSRect)dirty {
    NSRect box = self.bounds;
    if (!_owner || NSIsEmptyRect(box)) return;
    CGFloat scale = self.window.backingScaleFactor;
    DraculaFrame frame = dracula_render(_owner, box.size.width, box.size.height, scale > 0 ? scale : 1);
    if (!frame.pixels || !frame.width || !frame.height) {
        [self stopAnimation];
        [NSColor.windowBackgroundColor setFill];
        NSRectFill(dirty);
        return;
    }
    // Quartz may defer drawing until after the next frame. Keep immutable
    // bytes for the provider while Blood reuses its offscreen readback.
    size_t stride = (size_t)frame.width * 4;
    CFDataRef bytes = CFDataCreate(NULL, frame.pixels, stride * frame.height);
    CGDataProviderRef source = bytes ? CGDataProviderCreateWithCFData(bytes) : NULL;
    if (bytes) CFRelease(bytes);
    if (!source) return;
    CGImageRef image = CGImageCreate(frame.width, frame.height, 8, 32, stride,
        NSColorSpace.sRGBColorSpace.CGColorSpace, kCGBitmapByteOrder32Little | kCGImageAlphaPremultipliedFirst,
        source, NULL, false, kCGRenderingIntentDefault);
    CGDataProviderRelease(source);
    if (!image) return;
    CGContextRef context = NSGraphicsContext.currentContext.CGContext;
    CGContextSaveGState(context);
    CGContextTranslateCTM(context, 0, NSMinY(box) + NSMaxY(box));
    CGContextScaleCTM(context, 1, -1);
    CGContextDrawImage(context, box, image);
    CGContextRestoreGState(context);
    CGImageRelease(image);
    if (!dracula_active(_owner)) {
        [self stopAnimation];
    } else if (!_animation && self.window && !self.hiddenOrHasHiddenAncestor) {
        __weak DraculaHostedView *weakSelf = self;
        // A one-shot callback only schedules another frame after a draw.
        // Closing or occluding the window cannot leave an idle timer loop.
        _animation = [NSTimer timerWithTimeInterval:1.0 / 60.0 repeats:NO block:^(NSTimer *timer) {
            DraculaHostedView *view = weakSelf;
            if (!view || !view.owner || view->_animation != timer) return;
            view->_animation = nil;
            view.needsDisplay = YES;
        }];
        [NSRunLoop.mainRunLoop addTimer:_animation forMode:NSRunLoopCommonModes];
    }
}

- (void)updateTrackingAreas {
    [super updateTrackingAreas];
    if (_tracking) [self removeTrackingArea:_tracking];
    _tracking = [[NSTrackingArea alloc] initWithRect:NSZeroRect
        options:NSTrackingActiveInKeyWindow | NSTrackingMouseMoved | NSTrackingMouseEnteredAndExited |
                NSTrackingInVisibleRect owner:self userInfo:nil];
    [self addTrackingArea:_tracking];
}

- (void)pointer:(NSEvent *)event kind:(uint32_t)kind {
    if (!_owner) return;
    _pointer = [self convertPoint:event.locationInWindow fromView:nil];
    float dx = 0, dy = 0;
    uint32_t wheel = 0;
    if (kind == D_WHEEL) {
        // AppKit reports content movement. Blood expects viewport offsets.
        CGFloat factor = event.hasPreciseScrollingDeltas ? -1 : -40;
        dx = event.scrollingDeltaX * factor;
        dy = event.scrollingDeltaY * factor;
        wheel = (event.hasPreciseScrollingDeltas ? D_WHEEL_PRECISE : D_WHEEL_NOTCH)
              | (wheelPhase(event.phase) << D_WHEEL_PHASE_SHIFT)
              | (wheelPhase(event.momentumPhase) << D_WHEEL_MOMENTUM_SHIFT);
    }
    dracula_input(_owner, kind, _pointer.x, _pointer.y, dx, dy, wheel, modifiers(event), NULL);
}

- (void)mouseEntered:(NSEvent *)event { [self pointer:event kind:D_MOVE]; }
- (void)mouseMoved:(NSEvent *)event { [self pointer:event kind:D_MOVE]; }
- (void)mouseDragged:(NSEvent *)event { [self pointer:event kind:D_MOVE]; }
- (void)mouseExited:(NSEvent *)event { [self pointer:event kind:D_MOVE]; }
- (void)mouseDown:(NSEvent *)event {
    [self.window makeFirstResponder:self];
    [self pointer:event kind:D_DOWN];
}
- (void)mouseUp:(NSEvent *)event { [self pointer:event kind:D_UP]; }
- (void)scrollWheel:(NSEvent *)event { [self pointer:event kind:D_WHEEL]; }

- (BOOL)resignFirstResponder {
    if (![super resignFirstResponder]) return NO;
    if (_marked) { [self.inputContext discardMarkedText]; [self unmarkText]; }
    if (_owner) dracula_input(_owner, D_CANCEL, 0, 0, 0, 0, 0, 0, NULL);
    return YES;
}

- (void)keyDown:(NSEvent *)event {
    if (!_owner) return;
    uint32_t mods = modifiers(event);
    uint32_t key = namedKey(event.keyCode);
    if (!key && (mods & (D_CMD | D_CTRL)) && event.charactersIgnoringModifiers.length == 1) {
        unichar letter = [event.charactersIgnoringModifiers characterAtIndex:0];
        if (letter >= 32) key = letter;
    }
    if (key && !self.hasMarkedText) {
        dracula_input(_owner, D_KEY, 0, 0, 0, 0, key, mods, NULL);
    } else {
        [self interpretKeyEvents:@[event]];
    }
}

// NSTextInputClient keeps composed text separate from named shortcut keys.
// The host can only query the marked segment. The scene owns the document.
- (void)insertText:(id)value replacementRange:(NSRange)range {
    NSString *text = plainText(value);
    [self unmarkText];
    if (_owner && text.length) dracula_input(_owner, D_TEXT, 0, 0, 0, 0, 0, 0, text.UTF8String);
}

- (void)setMarkedText:(id)value selectedRange:(NSRange)selection replacementRange:(NSRange)range {
    NSString *text = plainText(value);
    if (!text.length) { [self unmarkText]; return; }
    _marked = [text copy];
    NSUInteger start = MIN(selection.location, _marked.length);
    NSUInteger end = start + MIN(selection.length, _marked.length - start);
    _selection = NSMakeRange(start, end - start);
    NSUInteger x = [[_marked substringToIndex:start] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    NSUInteger y = [[_marked substringToIndex:end] lengthOfBytesUsingEncoding:NSUTF8StringEncoding];
    if (_owner) dracula_input(_owner, D_PREEDIT, x, y, 0, 0, 0, 0, _marked.UTF8String);
}

- (void)unmarkText {
    if (_owner && _marked.length) dracula_input(_owner, D_PREEDIT, 0, 0, 0, 0, 0, 0, "");
    _marked = nil;
}
- (BOOL)hasMarkedText { return _marked.length != 0; }
- (NSRange)markedRange { return _marked.length ? NSMakeRange(0, _marked.length) : NSMakeRange(NSNotFound, 0); }
- (NSRange)selectedRange { return _marked.length ? _selection : NSMakeRange(0, 0); }
- (NSArray<NSAttributedStringKey> *)validAttributesForMarkedText { return @[]; }
- (NSAttributedString *)attributedSubstringForProposedRange:(NSRange)range actualRange:(NSRangePointer)actual {
    if (!_marked.length || range.location >= _marked.length) {
        if (actual) *actual = NSMakeRange(NSNotFound, 0);
        return nil;
    }
    NSRange part = NSIntersectionRange(range, self.markedRange);
    if (actual) *actual = part;
    return part.length ? [[NSAttributedString alloc] initWithString:[_marked substringWithRange:part]] : nil;
}
- (NSUInteger)characterIndexForPoint:(NSPoint)point { return NSNotFound; }
- (NSRect)firstRectForCharacterRange:(NSRange)range actualRange:(NSRangePointer)actual {
    if (actual) *actual = self.selectedRange;
    NSRect anchor = [self convertRect:NSMakeRect(_pointer.x, _pointer.y, 1, 16) toView:nil];
    return [self.window convertRectToScreen:anchor];
}
@end

int dracula_platform_attach(DraculaView *view, void *parent) {
    if (!NSThread.isMainThread || !view || !parent) return 0;
    NSView *container = (__bridge NSView *)parent;
    if (![container isKindOfClass:NSView.class]) return 0;
    DraculaHostedView *child = [[DraculaHostedView alloc] initWithFrame:container.bounds];
    if (!child) return 0;
    child.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
    child.owner = view;
    dracula_mounted(view, (__bridge void *)child);
    [container addSubview:child];
    return 1;
}

void dracula_platform_detach(DraculaView *view) {
    DraculaHostedView *child = (__bridge DraculaHostedView *)dracula_native(view);
    [child retire];
    [child removeFromSuperview];
}

void dracula_platform_invalidate(DraculaView *view) {
    NSView *child = (__bridge NSView *)dracula_native(view);
    child.needsDisplay = YES;
}
