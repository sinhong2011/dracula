#ifndef DRACULA_INTERNAL_H
#define DRACULA_INTERNAL_H
#include "dracula.h"
enum { D_MOVE=1, D_DOWN, D_UP, D_WHEEL, D_KEY, D_TEXT, D_CANCEL, D_PREEDIT };
enum { D_TAB=1, D_ENTER, D_ESCAPE, D_BACKSPACE, D_SPACE, D_DELETE, D_HOME,
       D_END, D_PAGEUP, D_PAGEDOWN, D_LEFT, D_RIGHT, D_UP_KEY, D_DOWN_KEY };
enum { D_CMD=1, D_SHIFT=2, D_OPT=4, D_CTRL=8 };
// On D_WHEEL, the otherwise unused key carries Blood's ui.engine wheel
// bits. ABI 1 hosts send zero and earlier modules simply ignore the field.
enum { D_WHEEL_PHASE_SHIFT=16, D_WHEEL_MOMENTUM_SHIFT=19,
       D_WHEEL_PRECISE=1u<<22, D_WHEEL_NOTCH=1u<<23, D_WHEEL_PAGE=1u<<24 };
typedef struct DraculaFrame {
    const uint8_t *pixels; // tightly packed BGRA, top down
    uint32_t width, height;
} DraculaFrame;

// Platform supplies these functions. attach must call dracula_mounted
// before exposing the child. invalidate schedules a new draw.
int dracula_platform_attach(DraculaView *view, void *parent);
void dracula_platform_detach(DraculaView *view);
void dracula_platform_invalidate(DraculaView *view);

// Core supplies these functions. unmounted clears the native pointer and
// retires Blood state, leaving the public handle for dracula_detach.
void dracula_mounted(DraculaView *view, void *native);
void dracula_unmounted(DraculaView *view);
int dracula_input(DraculaView *view, uint32_t kind, float x, float y, float dx, float dy,
                  uint32_t key, uint32_t mods, const char *text);
int dracula_active(const DraculaView *view);
// Pass logical points, and the current backing scale. Frame valid until
// next render or removal. Call again at display rate while active.
DraculaFrame dracula_render(DraculaView *view, float width, float height, float scale);
#endif
