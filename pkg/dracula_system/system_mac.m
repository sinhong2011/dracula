#import <Foundation/Foundation.h>
#import <Security/Security.h>
#import <AVFoundation/AVFoundation.h>
#import <ApplicationServices/ApplicationServices.h>
#import <CoreGraphics/CoreGraphics.h>
#include <stdatomic.h>
#include "system.h"

static uint32_t credential_result(OSStatus status) {
    switch (status) {
        case errSecSuccess: return SAVED;
        case errSecItemNotFound: return MISSING;
        case errSecAuthFailed:
        case errSecUserCanceled:
        case errSecInteractionNotAllowed: return LOCKED;
        case errSecNotAvailable: return UNAVAILABLE;
        default: return STORAGE_ERROR;
    }
}

uint32_t dracula_system_credential(uint32_t op, const uint8_t *service, size_t sn,
    const uint8_t *account, size_t an, const uint8_t *value, size_t n,
    uint8_t *out, size_t capacity) {
    if (!valid_key(service, sn) || !valid_key(account, an)) return INVALID_KEY;
    @autoreleasepool {
        char svc[2 * KEY_BYTES + 9] = "Dracula/";
        char key[2 * KEY_BYTES + 1];
        encode_key(svc + 8, service, sn);
        encode_key(key, account, an);
        NSMutableDictionary *query = [@{
            (__bridge id)kSecClass: (__bridge id)kSecClassGenericPassword,
            (__bridge id)kSecAttrService: [NSString stringWithUTF8String:svc],
            (__bridge id)kSecAttrAccount: [NSString stringWithUTF8String:key]
        } mutableCopy];
        if (op == REMOVE_SECRET)
            return credential_result(SecItemDelete((__bridge CFDictionaryRef)query));
        if (op == SET_SECRET) {
            if (!value || !n || n > VALUE_BYTES) return INVALID_KEY;
            NSData *data = [NSData dataWithBytes:value length:n];
            NSDictionary *fields = @{ (__bridge id)kSecValueData: data };
            OSStatus status = SecItemUpdate((__bridge CFDictionaryRef)query, (__bridge CFDictionaryRef)fields);
            if (status == errSecItemNotFound) {
                [query addEntriesFromDictionary:fields];
                status = SecItemAdd((__bridge CFDictionaryRef)query, NULL);
            }
            return credential_result(status);
        }
        if (op != GET_SECRET || !out) return INVALID_KEY;
        query[(__bridge id)kSecReturnData] = @YES;
        query[(__bridge id)kSecMatchLimit] = (__bridge id)kSecMatchLimitOne;
        CFTypeRef raw = NULL;
        OSStatus status = SecItemCopyMatching((__bridge CFDictionaryRef)query, &raw);
        NSData *data = CFBridgingRelease(raw);
        if (status != errSecSuccess) return credential_result(status);
        if (!data.length || data.length > VALUE_BYTES || data.length > capacity) return STORAGE_ERROR;
        memcpy(out, data.bytes, data.length);
        return SECRET_BASE + (uint32_t)data.length;
    }
}

static atomic_bool outstanding[2];

static uint32_t media_access(uint32_t kind, uint32_t prompt) {
    AVMediaType type = kind == CAMERA ? AVMediaTypeVideo : AVMediaTypeAudio;
    switch ([AVCaptureDevice authorizationStatusForMediaType:type]) {
        case AVAuthorizationStatusAuthorized: return GRANTED;
        case AVAuthorizationStatusDenied: return DENIED;
        case AVAuthorizationStatusRestricted: return RESTRICTED;
        case AVAuthorizationStatusNotDetermined: break;
        default: return UNSUPPORTED;
    }
    if (atomic_load(&outstanding[kind])) return PENDING;
    if (!prompt) return UNDECIDED;
    // A request without a usage description terminates the calling app.
    NSString *field = kind == CAMERA ? @"NSCameraUsageDescription" : @"NSMicrophoneUsageDescription";
    id usage = [NSBundle.mainBundle objectForInfoDictionaryKey:field];
    if (![usage isKindOfClass:NSString.class] ||
        ![usage stringByTrimmingCharactersInSet:NSCharacterSet.whitespaceAndNewlineCharacterSet].length)
        return NEEDS_USAGE;
    if (!atomic_exchange(&outstanding[kind], true)) {
        [AVCaptureDevice requestAccessForMediaType:type completionHandler:^(BOOL allowed) {
            (void)allowed;
            atomic_store(&outstanding[kind], false);
        }];
    }
    return PENDING;
}

uint32_t dracula_system_permission(uint32_t kind, uint32_t prompt) {
    @autoreleasepool {
        if (kind == CAMERA || kind == MICROPHONE) return media_access(kind, prompt);
        if (kind == SCREEN_RECORDING) {
            if (CGPreflightScreenCaptureAccess()) return GRANTED;
            if (prompt && CGRequestScreenCaptureAccess()) return GRANTED;
            return OPEN_SETTINGS;
        }
        if (kind == ACCESSIBILITY) {
            if (AXIsProcessTrusted()) return GRANTED;
            if (prompt) {
                NSDictionary *options = @{ (__bridge id)kAXTrustedCheckOptionPrompt: @YES };
                if (AXIsProcessTrustedWithOptions((__bridge CFDictionaryRef)options)) return GRANTED;
            }
            return OPEN_SETTINGS;
        }
        return UNSUPPORTED;
    }
}
