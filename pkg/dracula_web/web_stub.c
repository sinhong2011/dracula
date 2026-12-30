#include <stdint.h>

// A host without an embedded browser can always render a native reply instead.
uint32_t dracula_web_desktop_scale(void) { return 0; }
void dracula_web_desktop_detach(uint64_t host) { (void)host; }
uint32_t dracula_web_desktop_present(uint64_t host, const uint8_t *title, uint64_t length,
    float w, float h, float min_w, float min_h, uint64_t frame, uint32_t wait_ms, uint32_t visible) {
    (void)host; (void)title; (void)length; (void)w; (void)h;
    (void)min_w; (void)min_h; (void)frame; (void)wait_ms; (void)visible;
    return 0;
}
uint32_t dracula_web_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t length,
    float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    (void)host; (void)slot; (void)html; (void)length;
    (void)x; (void)y; (void)w; (void)h; (void)cx; (void)cy; (void)cw; (void)ch;
    return 0;
}
void dracula_web_close(uint64_t host, uint32_t slot) { (void)host; (void)slot; }

uint32_t dracula_web_app_sync(uint64_t host, uint32_t slot, const uint8_t *html, uint64_t length,
    float x, float y, float w, float h, float cx, float cy, float cw, float ch) {
    return dracula_web_sync(host, slot, html, length, x, y, w, h, cx, cy, cw, ch);
}
uint32_t dracula_web_app_send(uint64_t host, uint32_t slot, const uint8_t *text, uint64_t length) {
    (void)host; (void)slot; (void)text; (void)length;
    return 0;
}
uint64_t dracula_web_app_take(uint64_t host, uint32_t slot, uint8_t *out, uint64_t cap) {
    (void)host; (void)slot; (void)out; (void)cap;
    return 0;
}
