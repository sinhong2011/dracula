#import <AppKit/AppKit.h>
#import <Carbon/Carbon.h>
#include "activation.c"

static BOOL enqueue(NSString *text, char kind) {
    if (!text.length || text.length > LIMIT - 2) return NO;
    NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
    if (!data.length || data.length > LIMIT - 2 || memchr(data.bytes, 0, data.length)) return NO;
    uint8_t frame[LIMIT] = {(uint8_t)kind, 0};
    memcpy(frame + 2, data.bytes, data.length);
    return put(&local, frame, data.length + 2);
}

@interface DraculaActivationEvents : NSObject
@end

@implementation DraculaActivationEvents
- (void)receive:(NSAppleEventDescriptor *)event reply:(NSAppleEventDescriptor *)reply {
    NSAppleEventDescriptor *item = [event paramDescriptorForKeyword:keyDirectObject];
    BOOL ok = NO;
    if (event.eventID == kAEGetURL) {
        ok = enqueue(item.stringValue, 'U');
    } else if (event.eventID == kAEOpenDocuments) {
        NSInteger n = item.numberOfItems;
        ok = n > 0 && n <= SLOTS - (NSInteger)local.used;
        uint32_t start = local.used;
        for (NSInteger i = 1; ok && i <= n; ++i) {
            NSAppleEventDescriptor *entry = [item descriptorAtIndex:i];
            NSURL *url = [entry coerceToDescriptorType:typeFileURL].fileURLValue;
            ok = url.isFileURL && enqueue(url.path, 'F');
        }
        if (!ok) local.used = start;
    }
    if (!ok) [reply setParamDescriptor:[NSAppleEventDescriptor descriptorWithInt32:errAEEventNotHandled]
                            forKeyword:keyErrorNumber];
}
@end

static DraculaActivationEvents *events;
static BOOL urls, files;

/* Register only the event classes the bundle explicitly opts into. */
static void install_events(void) {
    NSBundle *bundle = NSBundle.mainBundle;
    urls = [[bundle objectForInfoDictionaryKey:@"CFBundleURLTypes"] count] > 0;
    files = [[bundle objectForInfoDictionaryKey:@"CFBundleDocumentTypes"] count] > 0;
    if (!urls && !files) return;
    [NSApplication sharedApplication];
    events = [DraculaActivationEvents new];
    NSAppleEventManager *manager = NSAppleEventManager.sharedAppleEventManager;
    if (urls) [manager setEventHandler:events andSelector:@selector(receive:reply:)
                        forEventClass:kInternetEventClass andEventID:kAEGetURL];
    if (files) [manager setEventHandler:events andSelector:@selector(receive:reply:)
                         forEventClass:kCoreEventClass andEventID:kAEOpenDocuments];
}

static void remove_events(void) {
    if (!events) return;
    NSAppleEventManager *manager = NSAppleEventManager.sharedAppleEventManager;
    if (urls) [manager removeEventHandlerForEventClass:kInternetEventClass andEventID:kAEGetURL];
    if (files) [manager removeEventHandlerForEventClass:kCoreEventClass andEventID:kAEOpenDocuments];
    events = nil;
}
