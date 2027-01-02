// The optional WinUI adapter and the Blood host communicate on the HWND's STA.
// Only borrowed strings cross this boundary. Each side owns its allocations.
#pragma once
#include <stdint.h>

typedef struct DraculaWinTheme {
    uint32_t dark, accent, ink, muted, surface, canvas, sidebar, on_accent, language;
    float scale;
} DraculaWinTheme;

typedef struct DraculaWinItem {
    uint32_t slot, kind, state;
    const uint8_t *text, *detail, *note;
    uint64_t text_len, detail_len, note_len;
    float x, y, w, h, cx, cy, cw, ch;
} DraculaWinItem;

typedef struct DraculaWinAPI {
    uint32_t (*available)(HWND parent);
    uint32_t (*begin)(HWND parent, const DraculaWinTheme *theme);
    uint32_t (*block)(HWND parent, float x, float y, float w, float h);
    uint32_t (*place)(HWND parent, const DraculaWinItem *item);
    uint32_t (*end)(HWND parent);
    uint64_t (*pop)(HWND parent);
    void (*clear)(HWND parent);
} DraculaWinAPI;

typedef const DraculaWinAPI *(*DraculaWinConnect)(uint32_t version, void (*wake)(void));
#define DRACULA_WINUI_ABI 2u
