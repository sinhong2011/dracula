// Statically linked into the disposable tray preview only. No screen capture,
// event injection, window-server enumeration or access to other applications.
#import <AppKit/AppKit.h>

@interface DraculaTrayTarget : NSObject
+ (NSStatusItem *)statusItem;
+ (NSMenu *)statusMenu;
+ (void)showMenu;
@end

static BOOL saveContent(NSView *view) {
    NSRect bounds = view.bounds;
    if (NSIsEmptyRect(bounds) || bounds.size.width > 2048 || bounds.size.height > 2048) return NO;
    NSBitmapImageRep *content = [view bitmapImageRepForCachingDisplayInRect:bounds];
    if (!content) return NO;
    [view cacheDisplayInRect:bounds toBitmapImageRep:content];
    NSInteger w = content.pixelsWide, h = content.pixelsHigh;

    // Only the actual AppKit menu content is available here. Window-server
    // blur is not part of that view. Flatten transparency over the system
    // background for the menu's effective appearance so labels stay legible.
    NSBitmapImageRep *image = [[NSBitmapImageRep alloc]
        initWithBitmapDataPlanes:NULL pixelsWide:w pixelsHigh:h bitsPerSample:8 samplesPerPixel:4
        hasAlpha:YES isPlanar:NO colorSpaceName:NSDeviceRGBColorSpace bytesPerRow:0 bitsPerPixel:0];
    NSGraphicsContext *context = [NSGraphicsContext graphicsContextWithBitmapImageRep:image];
    if (!context || !image.bitmapData) return NO;
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = context;
    NSRect pixels = NSMakeRect(0, 0, w, h);
    [view.effectiveAppearance performAsCurrentDrawingAppearance:^{
        [[NSColor.windowBackgroundColor colorWithAlphaComponent:1] setFill];
        NSRectFill(pixels);
    }];
    BOOL drawn = [content drawInRect:pixels fromRect:NSZeroRect operation:NSCompositingOperationSourceOver
                            fraction:1 respectFlipped:NO hints:nil];
    [NSGraphicsContext restoreGraphicsState];
    if (!drawn) return NO;
    // Fail a blank capture instead of publishing a plausible empty panel.
    NSUInteger marks = 0;
    const unsigned char *first = image.bitmapData;
    for (NSInteger y = 0; y < h; y++) {
        const unsigned char *row = first + y * image.bytesPerRow;
        for (NSInteger x = 0; x < w; x++) {
            if (abs(row[x * 4] - first[0]) > 40 && ++marks >= 16) {
                NSData *png = [image representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
                return [png writeToFile:@"surface.png" options:NSDataWritingWithoutOverwriting error:nil];
            }
        }
    }
    return NO;
}

void dracula_review_menu(void) {
    @autoreleasepool {
        NSMenu *menu = DraculaTrayTarget.statusMenu;
        if (!NSThread.isMainThread || !DraculaTrayTarget.statusItem.button || !menu.numberOfItems) return;
        for (NSMenuItem *item in menu.itemArray) {
            if (!item.isSeparatorItem && !item.title.length) return;
        }
        NSSet *prior = [NSSet setWithArray:NSApp.windows];
        // showMenu enters AppKit's nested tracking loop. Only consider the
        // popup that this call just opened, excluding larger backdrop windows.
        NSTimer *timer = [NSTimer timerWithTimeInterval:0.24 repeats:NO block:^(NSTimer *unused) {
            (void)unused;
            NSSize expected = menu.size;
            for (NSWindow *window in NSApp.windows) {
                if ([prior containsObject:window] || !window.visible || window.level != NSPopUpMenuWindowLevel) continue;
                NSSize size = window.frame.size;
                if (fabs(size.width - expected.width) > 2 || fabs(size.height - expected.height) > 2) continue;
                if (saveContent(window.contentView)) break;
            }
            [menu cancelTrackingWithoutAnimation];
        }];
        [NSRunLoop.currentRunLoop addTimer:timer forMode:NSEventTrackingRunLoopMode];
        [NSRunLoop.currentRunLoop addTimer:timer forMode:NSRunLoopCommonModes];
        [DraculaTrayTarget showMenu];
        [timer invalidate];
    }
}
