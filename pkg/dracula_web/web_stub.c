#include <stdint.h>

// A host without an embedded browser can always render a native reply instead.
uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t length,
    float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    (void)host; (void)slot; (void)html; (void)length;
    (void)x; (void)y; (void)w; (void)h; (void)cx; (void)cy; (void)cw; (void)ch;
    return 0;
}
void dracula_web_close(uint64_t host, uint32_t slot) { (void)host; (void)slot; }
