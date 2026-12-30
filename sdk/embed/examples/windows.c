// A plain Win32 app owns its window, toolbar, two embedded children and loop.
// Pass the absolute path to the trusted Blood counter DLL. Add --test to run
// hidden, with input sent to the child HWNDs and rendering checked in memory.
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <windowsx.h>
#include <shellapi.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "dracula.h"

#ifdef _MSC_VER
#pragma comment(linker, "/manifestdependency:\"type='win32' name='Microsoft.Windows.Common-Controls' version='6.0.0.0' processorArchitecture='*' publicKeyToken='6595b64144ccf1df' language='*'\"")
#endif

enum { RESET = 101, TOGGLE, THEMES, EVENTS };
static const char left_config[] = "{\"count\":2,\"dark\":false,\"locale\":\"en\"}";
static const char right_config[] = "{\"count\":8,\"dark\":true,\"locale\":\"zh-Hant\"}";
static const char get[] = "{\"op\":\"get\"}";

typedef struct {
    DraculaModule *module;
    DraculaView *left, *right;
    HWND status, reset, toggle, themes;
    HFONT font;
    BOOL left_dark, testing;
} Host;

static int px(HWND hwnd, int points) {
    return MulDiv(points, (int)GetDpiForWindow(hwnd), 96);
}

static void layout(HWND hwnd, Host *host) {
    RECT box;
    if (!GetClientRect(hwnd, &box)) return;
    int gap = px(hwnd, 16), top = px(hwnd, 60), button = px(hwnd, 112);
    int width = box.right - 2 * gap, height = box.bottom - top - gap;
    if (width < 3 * button + 4 * gap || height <= 0) return;
    int split = host->right ? (width - gap) / 2 : width;
    int y = px(hwnd, 12), h = px(hwnd, 34);
    if (host->status) {
        MoveWindow(host->status, gap, y, width - 3 * button - 3 * gap, h, TRUE);
        MoveWindow(host->themes, box.right - 3 * (button + gap), y, button, h, TRUE);
        MoveWindow(host->reset, box.right - 2 * (button + gap), y, button, h, TRUE);
        MoveWindow(host->toggle, box.right - button - gap, y, button, h, TRUE);
    }
    if (host->left) MoveWindow(dracula_native(host->left), gap, top, split, height, TRUE);
    if (host->right) MoveWindow(dracula_native(host->right), split + 2 * gap, top,
                                width - split - gap, height, TRUE);
}

static void set_font(HWND hwnd, Host *host) {
    NONCLIENTMETRICSW metrics = {0};
    metrics.cbSize = sizeof(metrics);
    if (!SystemParametersInfoForDpi(SPI_GETNONCLIENTMETRICS, sizeof(metrics), &metrics,
                                    0, GetDpiForWindow(hwnd))) return;
    HFONT font = CreateFontIndirectW(&metrics.lfMessageFont);
    if (!font) return;
    SendMessageW(host->status, WM_SETFONT, (WPARAM)font, TRUE);
    SendMessageW(host->reset, WM_SETFONT, (WPARAM)font, TRUE);
    SendMessageW(host->toggle, WM_SETFONT, (WPARAM)font, TRUE);
    SendMessageW(host->themes, WM_SETFONT, (WPARAM)font, TRUE);
    if (host->font) DeleteObject(host->font);
    host->font = font;
}

// The example's responses have a fixed schema and nonnegative integer fields.
static int number(const char *json, const char *field) {
    const char *start = strstr(json, field);
    if (!start) return -1;
    char *end;
    start += strlen(field);
    long n = strtol(start, &end, 10);
    return end == start || (*end != ',' && *end != '}') ? -1 : (int)n;
}

static int value(DraculaView *view, const char *request) {
    char json[DRACULA_BUFFER];
    if (dracula_call(view, request, json, sizeof(json)) <= 0) return -1;
    return number(json, "\"count\":");
}

static void refresh_total(Host *host) {
    int a = value(host->left, get), b = host->right ? value(host->right, get) : 0;
    wchar_t title[64];
    swprintf(title, 64, L"Total  %d", a + b);
    SetWindowTextW(host->status, a < 0 || b < 0 ? L"Counter unavailable" : title);
}

static void refresh_themes(Host *host) {
    const char *dark = "{\"op\":\"theme\",\"dark\":true}";
    const char *light = "{\"op\":\"theme\",\"dark\":false}";
    value(host->left, host->left_dark ? dark : light);
    if (host->right) value(host->right, host->left_dark ? light : dark);
}

static void toggle_right(HWND hwnd, Host *host) {
    if (host->right) {
        dracula_detach(host->right);
        host->right = NULL;
    } else host->right = dracula_attach(host->module, hwnd, right_config);
    SetWindowTextW(host->toggle, host->right ? L"Remove right" : L"Add right");
    refresh_total(host);
    refresh_themes(host);
    layout(hwnd, host);
}

static LRESULT CALLBACK host_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    Host *host = (Host *)GetWindowLongPtrW(hwnd, GWLP_USERDATA);
    if (msg == WM_NCCREATE) {
        host = ((CREATESTRUCTW *)lp)->lpCreateParams;
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, (LONG_PTR)host);
    }
    if (!host) return DefWindowProcW(hwnd, msg, wp, lp);
    switch (msg) {
        case WM_GETMINMAXINFO: {
            MINMAXINFO *limits = (MINMAXINFO *)lp;
            limits->ptMinTrackSize.x = px(hwnd, 632);
            limits->ptMinTrackSize.y = px(hwnd, 304);
            return 0;
        }
        case WM_SIZE:
            if (wp != SIZE_MINIMIZED) layout(hwnd, host);
            return 0;
        case WM_DPICHANGED: {
            RECT r = *(RECT *)lp;
            SetWindowPos(hwnd, NULL, r.left, r.top, r.right - r.left, r.bottom - r.top,
                         SWP_NOZORDER | SWP_NOACTIVATE);
            if (host->status) set_font(hwnd, host);
            layout(hwnd, host);
            return 0;
        }
        case WM_COMMAND:
            if (LOWORD(wp) == RESET) {
                const char *reset = "{\"op\":\"set\",\"count\":0}";
                value(host->left, reset);
                if (host->right) value(host->right, reset);
                refresh_total(host);
                return 0;
            }
            if (LOWORD(wp) == THEMES) {
                host->left_dark = !host->left_dark;
                refresh_themes(host);
                return 0;
            }
            if (LOWORD(wp) == TOGGLE) {
                toggle_right(hwnd, host);
                return 0;
            }
            break;
        case WM_TIMER:
            if (wp == EVENTS) {
                char event[DRACULA_BUFFER];
                BOOL changed = FALSE;
                while (dracula_take(host->left, event, sizeof(event)) > 0) changed = TRUE;
                while (host->right && dracula_take(host->right, event, sizeof(event)) > 0) changed = TRUE;
                if (changed) refresh_total(host);
                return 0;
            }
            break;
        case WM_DESTROY:
            KillTimer(hwnd, EVENTS);
            if (!host->testing) PostQuitMessage(0);
            return 0;
    }
    return DefWindowProcW(hwnd, msg, wp, lp);
}

static int populate(HWND hwnd, Host *host) {
    DWORD style = WS_CHILD | WS_VISIBLE | WS_TABSTOP;
    HINSTANCE instance = GetModuleHandleW(NULL);
    host->status = CreateWindowExW(0, L"STATIC", L"", WS_CHILD | WS_VISIBLE | SS_CENTERIMAGE,
                                     0, 0, 0, 0, hwnd, NULL, instance, NULL);
    host->reset = CreateWindowExW(0, L"BUTTON", L"Reset counters", style, 0, 0, 0, 0, hwnd, (HMENU)RESET, instance, NULL);
    host->themes = CreateWindowExW(0, L"BUTTON", L"Swap themes", style, 0, 0, 0, 0, hwnd, (HMENU)THEMES, instance, NULL);
    host->toggle = CreateWindowExW(0, L"BUTTON", L"Remove right", style, 0, 0, 0, 0, hwnd, (HMENU)TOGGLE, instance, NULL);
    if (!host->status || !host->reset || !host->toggle || !host->themes) return 0;
    set_font(hwnd, host);
    host->left = dracula_attach(host->module, hwnd, left_config);
    host->right = dracula_attach(host->module, hwnd, right_config);
    if (!host->left || !host->right) return 0;
    refresh_total(host);
    layout(hwnd, host);
    return 1;
}

// Request a real WM_PRINTCLIENT paint without showing or capturing the desktop.
// Check for non-uniform content and return a digest of the rendered colors.
static uint32_t snapshot(HWND hwnd) {
    RECT box;
    if (!GetClientRect(hwnd, &box) || !box.right || !box.bottom) return 0;
    BITMAPINFO info = {0};
    info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
    info.bmiHeader.biWidth = box.right;
    info.bmiHeader.biHeight = -box.bottom;
    info.bmiHeader.biPlanes = 1;
    info.bmiHeader.biBitCount = 32;
    HDC dc = CreateCompatibleDC(NULL);
    if (!dc) return 0;
    void *data = NULL;
    HBITMAP map = CreateDIBSection(dc, &info, DIB_RGB_COLORS, &data, NULL, 0);
    uint32_t digest = 2166136261u;
    size_t changed = 0;
    if (map) {
        HGDIOBJ old = SelectObject(dc, map);
        SendMessageW(hwnd, WM_PRINTCLIENT, (WPARAM)dc, PRF_CLIENT);
        GdiFlush();
        uint32_t *pixels = data;
        for (size_t i = 0; i < (size_t)box.right * box.bottom; ++i) {
            if ((pixels[i] ^ pixels[0]) & 0xffffffu) changed++;
            digest = (digest ^ (pixels[i] & 0xffffffu)) * 16777619u;
        }
        SelectObject(dc, old);
        DeleteObject(map);
    }
    DeleteDC(dc);
    return changed > 100 ? digest : 0;
}

#define CHECK(expr) do { if (!(expr)) { fprintf(stderr, "Win32 test failed at %d: %s\n", __LINE__, #expr); return 1; } } while (0)

static int check_host(HWND hwnd, Host *host) {
    HWND a = dracula_native(host->left), b = dracula_native(host->right);
    CHECK(a && b && a != b && GetParent(a) == hwnd && GetParent(b) == hwnd);
    CHECK(!dracula_close(host->module));
    uint32_t light = snapshot(a), dark = snapshot(b);
    CHECK(light && dark && light != dark);
    CHECK(dracula_frames(host->left) && dracula_frames(host->right));
    char json[DRACULA_BUFFER];
    CHECK(dracula_call(host->left, "{", json, sizeof(json)) < 0);
    CHECK(dracula_call(host->left, get, json, sizeof(json)) > 0);
    CHECK(number(json, "\"count\":") == 2 && value(host->right, get) == 8);
    int x = number(json, "\"x\":"), y = number(json, "\"y\":");
    CHECK(x > 0 && y > 0);
    LPARAM hit = MAKELPARAM(px(a, x), px(a, y));
    SendMessageW(a, WM_MOUSEMOVE, 0, hit);
    SendMessageW(a, WM_LBUTTONDOWN, MK_LBUTTON, hit);
    SendMessageW(a, WM_CAPTURECHANGED, 0, 0);
    SendMessageW(a, WM_LBUTTONUP, 0, hit);
    CHECK(snapshot(a) && value(host->left, get) == 2);
    CHECK(!dracula_take(host->left, json, sizeof(json)));
    SendMessageW(a, WM_LBUTTONDOWN, MK_LBUTTON, hit);
    SendMessageW(a, WM_LBUTTONUP, 0, hit);
    CHECK(snapshot(a) && value(host->left, get) == 3);
    CHECK(dracula_take(host->left, json, sizeof(json)) > 0);
    CHECK(strstr(json, "\"event\":\"changed\"") && number(json, "\"count\":") == 3);
    CHECK(!dracula_take(host->left, json, sizeof(json)) && !dracula_take(host->right, json, sizeof(json)));
    CHECK(value(host->right, get) == 8);
    refresh_total(host);
    wchar_t total[64];
    CHECK(GetWindowTextW(host->status, total, 64) && !wcscmp(total, L"Total  11"));
    SendMessageW(b, WM_KEYDOWN, VK_TAB, 0);
    CHECK(snapshot(b));
    SendMessageW(b, WM_KEYDOWN, VK_RETURN, 0);
    CHECK(snapshot(b) && value(host->right, get) == 7);
    SendMessageW(hwnd, WM_TIMER, EVENTS, 0);
    CHECK(GetWindowTextW(host->status, total, 64) && !wcscmp(total, L"Total  10"));
    CHECK(value(host->right, "{\"op\":\"set\",\"count\":17}") == 17);
    SendMessageW(hwnd, WM_COMMAND, THEMES, 0);
    CHECK(dracula_call(host->right, get, json, sizeof(json)) > 0 && strstr(json, "\"dark\":false"));
    uint32_t theme = snapshot(b);
    CHECK(theme && theme != dark && value(host->left, get) == 3);
    CHECK(!dracula_take(host->right, json, sizeof(json)));

    uint64_t frames = dracula_frames(host->left);
    RECT before, after;
    CHECK(GetClientRect(a, &before));
    CHECK(SetWindowPos(hwnd, NULL, 0, 0, px(hwnd, 900), px(hwnd, 396),
                       SWP_NOMOVE | SWP_NOZORDER | SWP_NOACTIVATE));
    CHECK(GetClientRect(a, &after) && after.right > before.right && after.bottom > before.bottom);
    CHECK(snapshot(a) && dracula_frames(host->left) > frames);
    CHECK(dracula_call(host->left, get, json, sizeof(json)) > 0);
    CHECK(number(json, "\"count\":") == 3 && value(host->right, get) == 17);
    int x2 = number(json, "\"x\":"), y2 = number(json, "\"y\":");
    CHECK(x2 > x && y2 > y);
    hit = MAKELPARAM(px(a, x2), px(a, y2));
    SendMessageW(a, WM_LBUTTONDOWN, MK_LBUTTON, hit);
    SendMessageW(a, WM_LBUTTONUP, 0, hit);
    CHECK(snapshot(a) && value(host->left, get) == 4);
    CHECK(dracula_take(host->left, json, sizeof(json)) > 0 && number(json, "\"count\":") == 4);
    SendMessageW(hwnd, WM_COMMAND, TOGGLE, 0);
    CHECK(!host->right && !IsWindow(b) && snapshot(a) && value(host->left, get) == 4);
    SendMessageW(hwnd, WM_COMMAND, TOGGLE, 0);
    CHECK(host->right && snapshot(dracula_native(host->right)) && value(host->right, get) == 8);
    SendMessageW(hwnd, WM_COMMAND, RESET, 0);
    CHECK(value(host->left, get) == 0 && value(host->right, get) == 0);
    CHECK(DestroyWindow(hwnd));
    CHECK(!dracula_native(host->left) && !dracula_native(host->right));
    CHECK(dracula_call(host->left, get, json, sizeof(json)) < 0);
    return 0;
}

static int run(const char *path, int test) {
    HINSTANCE instance = GetModuleHandleW(NULL);
    WNDCLASSW cls = {0};
    cls.hInstance = instance;
    cls.lpfnWndProc = host_proc;
    cls.lpszClassName = L"Dracula.CounterHost";
    cls.hbrBackground = GetSysColorBrush(COLOR_BTNFACE);
    cls.hCursor = LoadCursorW(NULL, MAKEINTRESOURCEW(32512));
    if (!RegisterClassW(&cls)) return 1;
    Host host = {0};
    host.testing = test;
    host.module = dracula_open(path);
    if (!host.module) {
        fprintf(stderr, "Unable to load the Dracula counter library.\n");
        return 1;
    }
    UINT dpi = GetDpiForSystem();
    HWND hwnd = CreateWindowExW(0, cls.lpszClassName, L"Dracula in Win32",
                               WS_OVERLAPPEDWINDOW | WS_CLIPCHILDREN, CW_USEDEFAULT, CW_USEDEFAULT,
                               MulDiv(740, dpi, 96), MulDiv(336, dpi, 96), NULL, NULL, instance, &host);
    int result = 1;
    if (hwnd && populate(hwnd, &host)) {
        if (test) result = check_host(hwnd, &host);
        else {
            ShowWindow(hwnd, SW_SHOW);
            SetTimer(hwnd, EVENTS, 50, NULL);
            MSG msg;
            while (GetMessageW(&msg, NULL, 0, 0) > 0) {
                // Tab navigates within a Blood scene. Ctrl+Tab leaves it
                // for the next native sibling, including the toolbar.
                if (msg.message == WM_KEYDOWN && msg.wParam == VK_TAB) {
                    BOOL embedded = msg.hwnd == dracula_native(host.left) ||
                                    (host.right && msg.hwnd == dracula_native(host.right));
                    if (!embedded || (GetKeyState(VK_CONTROL) & 0x8000)) {
                        HWND next = GetNextDlgTabItem(hwnd, msg.hwnd == hwnd ? NULL : msg.hwnd,
                                                     (GetKeyState(VK_SHIFT) & 0x8000) != 0);
                        if (next) { SetFocus(next); continue; }
                    }
                }
                TranslateMessage(&msg);
                DispatchMessageW(&msg);
            }
            result = 0;
        }
    } else fprintf(stderr, "Unable to create embedded views.\n");
    if (hwnd && IsWindow(hwnd)) DestroyWindow(hwnd);
    if (host.left) dracula_detach(host.left);
    if (host.right) dracula_detach(host.right);
    if (host.font) DeleteObject(host.font);
    UnregisterClassW(cls.lpszClassName, instance);
    if (!dracula_close(host.module)) return 1;
    return result;
}

int main(void) {
    int count = 0;
    WCHAR **args = CommandLineToArgvW(GetCommandLineW(), &count);
    if (!args || count < 2 || count > 3 || (count == 3 && wcscmp(args[2], L"--test"))) {
        fprintf(stderr, "Usage: counter-host.exe FULL_PATH_TO_COUNTER_DLL [--test]\n");
        if (args) LocalFree(args);
        return 2;
    }
    int bytes = WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, args[1], -1, NULL, 0, NULL, NULL);
    char *path = bytes > 0 ? malloc((size_t)bytes) : NULL;
    int valid = path && WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, args[1], -1, path, bytes, NULL, NULL);
    LocalFree(args);
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    int test = count == 3;
    int result = valid ? run(path, test) : 2;
    if (test && !result) {
        // Reopen on the same UI thread after all native children were retired.
        result = run(path, 1);
        if (!result) puts("Win32 rendering, mouse, keyboard, events, resize, reattach, teardown and reopen passed.");
    }
    free(path);
    return result;
}
