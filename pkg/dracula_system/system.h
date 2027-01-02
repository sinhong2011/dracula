#ifndef DRACULA_SYSTEM_H
#define DRACULA_SYSTEM_H
#include <stdint.h>
#include <stddef.h>
#include <string.h>

enum { KEY_BYTES = 256, VALUE_BYTES = 2560, SECRET_BASE = 16 };
enum { GET_SECRET, SET_SECRET, REMOVE_SECRET };
enum { SAVED, MISSING, INVALID_KEY, LOCKED, UNAVAILABLE, STORAGE_ERROR };
enum { CAMERA, MICROPHONE, SCREEN_RECORDING, ACCESSIBILITY };
enum { UNSUPPORTED, GRANTED, DENIED, RESTRICTED, UNDECIDED, PENDING, NEEDS_USAGE, OPEN_SETTINGS };

static inline int valid_key(const uint8_t *p, size_t n) {
    return p && n > 0 && n <= KEY_BYTES && !memchr(p, 0, n);
}

// Encode by byte so case-insensitive Windows matching cannot merge accounts.
static inline void encode_key(char *dest, const uint8_t *p, size_t n) {
    static const char hex[] = "0123456789abcdef";
    for (size_t i = 0; i < n; ++i) {
        *dest++ = hex[p[i] >> 4];
        *dest++ = hex[p[i] & 15];
    }
    *dest = 0;
}

// Successful reads return SECRET_BASE + the number of bytes copied.
uint32_t dracula_system_credential(uint32_t op, const uint8_t *service, size_t sn,
    const uint8_t *account, size_t an, const uint8_t *value, size_t n,
    uint8_t *out, size_t capacity);
uint32_t dracula_system_permission(uint32_t kind, uint32_t prompt);
#endif
