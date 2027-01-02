// Keep the core framework independent of WinUI and the Windows App SDK.
// Resolve the optional DLL only when an app opts in, never via PATH or cwd.
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
// The Windows CRT declares wcsrchr and memcpy in string.h. Its wchar.h
// also imports unused intrinsics rejected by Blood for fetched packages.
#include <string.h>
#include "winui_abi.h"

extern void *blood_win_hwnd_for_host(uint64_t);
extern void blood_win_wake_ui(void);
static INIT_ONCE loader = INIT_ONCE_STATIC_INIT;
static const DraculaWinAPI *api;

static BOOL CALLBACK load_adapter(PINIT_ONCE init, PVOID arg, PVOID *ctx) {
    (void)init; (void)arg; (void)ctx;
    WCHAR path[32768];
    DWORD n = GetModuleFileNameW(NULL, path, ARRAYSIZE(path));
    if (!n || n >= ARRAYSIZE(path)) return TRUE;
    WCHAR *file = wcsrchr(path, L'\\');
    static const WCHAR name[] = L"dracula_winui.dll";
    if (!file || (size_t)(file + 1 - path) + ARRAYSIZE(name) > ARRAYSIZE(path)) return TRUE;
    memcpy(file + 1, name, sizeof(name));
    HMODULE module = LoadLibraryExW(path, NULL, LOAD_LIBRARY_SEARCH_DLL_LOAD_DIR | LOAD_LIBRARY_SEARCH_SYSTEM32);
    if (!module) return TRUE;
    DraculaWinConnect connect = (DraculaWinConnect)GetProcAddress(module, "dracula_winui_connect");
    if (connect) api = connect(DRACULA_WINUI_ABI, blood_win_wake_ui);
    if (!api) FreeLibrary(module);
    return TRUE;
}

static HWND window_for(uint64_t host) {
    HWND hwnd = host ? blood_win_hwnd_for_host(host) : NULL;
    if (!hwnd || GetWindowThreadProcessId(hwnd, NULL) != GetCurrentThreadId()) return NULL;
    InitOnceExecuteOnce(&loader, load_adapter, NULL, NULL);
    return api ? hwnd : NULL;
}

uint32_t dracula_winui_available(uint64_t host) {
    HWND hwnd = window_for(host);
    return hwnd ? api->available(hwnd) : 0;
}

uint32_t dracula_winui_begin(uint64_t host, uint32_t dark, uint32_t accent, uint32_t ink,
                            uint32_t muted, uint32_t surface, uint32_t canvas, uint32_t sidebar,
                            uint32_t on_accent, uint32_t language, float scale) {
    HWND hwnd = window_for(host);
    DraculaWinTheme theme = {dark, accent, ink, muted, surface, canvas, sidebar, on_accent, language, scale};
    return hwnd ? api->begin(hwnd, &theme) : 0;
}

uint32_t dracula_winui_block(uint64_t host, float x, float y, float w, float h) {
    HWND hwnd = window_for(host);
    return hwnd ? api->block(hwnd, x, y, w, h) : 0;
}

uint32_t dracula_winui_place(uint64_t host, uint32_t slot, uint32_t kind, uint32_t state,
                         const uint8_t *text, uint64_t len, const uint8_t *detail, uint64_t detail_len,
                         const uint8_t *note, uint64_t note_len, float x, float y, float w, float h,
                         float cx, float cy, float cw, float ch) {
    HWND hwnd = window_for(host);
    DraculaWinItem item = {slot, kind, state, text, detail, note, len, detail_len, note_len,
                           x, y, w, h, cx, cy, cw, ch};
    return hwnd ? api->place(hwnd, &item) : 0;
}

uint32_t dracula_winui_end(uint64_t host) {
    HWND hwnd = window_for(host);
    return hwnd ? api->end(hwnd) : 0;
}

uint64_t dracula_winui_pop(uint64_t host) {
    HWND hwnd = window_for(host);
    return hwnd ? api->pop(hwnd) : 0;
}

void dracula_winui_clear(uint64_t host) {
    HWND hwnd = window_for(host);
    if (hwnd) api->clear(hwnd);
}
