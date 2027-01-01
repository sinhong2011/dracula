// The application owns the message loop and process DPI awareness. Each
// child hosts one Blood scene and repaints only on changes or animation.
#ifndef _WIN32_WINNT
#define _WIN32_WINNT 0x0A00
#endif
#define WIN32_LEAN_AND_MEAN
#include <windows.h>
#include <windowsx.h>
#include <imm.h>
#include <stdlib.h>
#include <string.h>
#include "dracula_internal.h"

static const wchar_t view_class[] = L"Dracula.EmbeddedView.1";
enum { FRAME_TIMER = 1 };

typedef struct {
    DraculaView *view;
    WCHAR high;
    BOOL tracking, pressed, ticking;
} Child;

static Child *child(HWND hwnd) {
    return (Child *)GetWindowLongPtrW(hwnd, GWLP_USERDATA);
}

static float scale_of(HWND hwnd) {
    UINT dpi = GetDpiForWindow(hwnd);
    return dpi ? (float)dpi / 96.f : 1.f;
}

// Match Blood's native Windows host: user-selected lines or characters per
// notch, or 7/8 of the logical viewport when Windows requests page scrolling.
static float wheel_points(int delta, UINT units, float viewport) {
    if (!delta || !units) return 0.f;
    float ticks = (float)delta / WHEEL_DELTA;
    if (units == WHEEL_PAGESCROLL) {
        float points = ticks * 0.875f * (viewport > 16384.f ? 16384.f : viewport);
        if (points > -1.f && points < 1.f) return delta < 0 ? -1.f : 1.f;
        return points;
    }
    return ticks * (units > 100 ? 100 : units) * (100.f / 3.f);
}

static uint32_t modifiers(void) {
    return ((GetKeyState(VK_CONTROL) & 0x8000) ? D_CTRL : 0) |
           ((GetKeyState(VK_MENU) & 0x8000) ? D_OPT : 0) |
           ((GetKeyState(VK_SHIFT) & 0x8000) ? D_SHIFT : 0);
}

static uint32_t named_key(WPARAM key) {
    switch (key) {
        case VK_TAB: return D_TAB;
        case VK_RETURN: return D_ENTER;
        case VK_ESCAPE: return D_ESCAPE;
        case VK_BACK: return D_BACKSPACE;
        case VK_SPACE: return D_SPACE;
        case VK_DELETE: return D_DELETE;
        case VK_HOME: return D_HOME;
        case VK_END: return D_END;
        case VK_PRIOR: return D_PAGEUP;
        case VK_NEXT: return D_PAGEDOWN;
        case VK_LEFT: return D_LEFT;
        case VK_RIGHT: return D_RIGHT;
        case VK_UP: return D_UP_KEY;
        case VK_DOWN: return D_DOWN_KEY;
        default: return 0;
    }
}

static void text_input(Child *c, uint32_t kind, const WCHAR *units, int count, int cursor) {
    char text[4097];
    int len = count ? WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, units, count,
                                          text, (int)sizeof(text) - 1, NULL, NULL) : 0;
    if ((count && !len) || memchr(text, 0, (size_t)len)) return;
    text[len] = 0;
    int pos = cursor > 0 && cursor < count
        ? WideCharToMultiByte(CP_UTF8, WC_ERR_INVALID_CHARS, units, cursor, NULL, 0, NULL, NULL)
        : (cursor <= 0 ? 0 : len);
    dracula_input(c->view, kind, (float)pos, (float)pos, 0, 0, 0, 0, text);
}

static void character(Child *c, UINT msg, WPARAM ch) {
    WCHAR pair[2] = {c->high, (WCHAR)ch};
    c->high = 0;
    // TranslateMessage also sends a WM_CHAR after VK_SPACE.
    if (ch < 32 || (msg == WM_CHAR && ch == 32) || ch == 127 || ch > 0x10ffff) return;
    if (msg == WM_UNICHAR && ch > 0xffff) {
        ch -= 0x10000;
        pair[0] = (WCHAR)(0xd800 + (ch >> 10));
        pair[1] = (WCHAR)(0xdc00 + (ch & 1023));
        text_input(c, D_TEXT, pair, 2, 0);
    } else if (msg == WM_CHAR && IS_HIGH_SURROGATE(ch)) {
        c->high = (WCHAR)ch;
    } else if (msg == WM_CHAR && IS_LOW_SURROGATE(ch) && pair[0]) {
        text_input(c, D_TEXT, pair, 2, 0);
    } else {
        text_input(c, D_TEXT, &pair[1], 1, 0);
    }
}

static void composition(Child *c, HIMC ime, DWORD part) {
    WCHAR units[4096];
    LONG bytes = ImmGetCompositionStringW(ime, part, NULL, 0);
    if (bytes < 0 || bytes > (LONG)sizeof(units) || bytes % 2) return;
    if (bytes && ImmGetCompositionStringW(ime, part, units, sizeof(units)) != bytes) return;
    BOOL preedit = part == GCS_COMPSTR;
    LONG pos = preedit ? ImmGetCompositionStringW(ime, GCS_CURSORPOS, NULL, 0) : 0;
    text_input(c, preedit ? D_PREEDIT : D_TEXT, units, (int)(bytes / 2), (int)pos);
}

static void paint(HWND hwnd, Child *c, HDC dc) {
    RECT r;
    if (!dc || !GetClientRect(hwnd, &r) || !r.right || !r.bottom) return;
    float scale = scale_of(hwnd);
    DraculaFrame frame = dracula_render(c->view, r.right / scale, r.bottom / scale, scale);
    if (frame.pixels && frame.width && frame.height) {
        BITMAPINFO info = {0};
        info.bmiHeader.biSize = sizeof(BITMAPINFOHEADER);
        info.bmiHeader.biWidth = (LONG)frame.width;
        info.bmiHeader.biHeight = -(LONG)frame.height;
        info.bmiHeader.biPlanes = 1;
        info.bmiHeader.biBitCount = 32;
        info.bmiHeader.biCompression = BI_RGB;
        int saved = SaveDC(dc);
        SetStretchBltMode(dc, HALFTONE);
        SetBrushOrgEx(dc, 0, 0, NULL);
        StretchDIBits(dc, 0, 0, r.right, r.bottom, 0, 0, (int)frame.width, (int)frame.height,
                      frame.pixels, &info, DIB_RGB_COLORS, SRCCOPY);
        if (saved) RestoreDC(dc, saved);
    } else {
        FillRect(dc, &r, GetSysColorBrush(COLOR_WINDOW));
    }
    BOOL active = frame.pixels && dracula_active(c->view);
    if (active && !c->ticking) c->ticking = SetTimer(hwnd, FRAME_TIMER, 16, NULL) != 0;
    if (!active && c->ticking) {
        KillTimer(hwnd, FRAME_TIMER);
        c->ticking = FALSE;
    }
}

static LRESULT CALLBACK view_proc(HWND hwnd, UINT msg, WPARAM wp, LPARAM lp) {
    Child *c = child(hwnd);
    if (msg == WM_NCCREATE) {
        c = calloc(1, sizeof(*c));
        if (!c) return FALSE;
        c->view = ((CREATESTRUCTW *)lp)->lpCreateParams;
        SetWindowLongPtrW(hwnd, GWLP_USERDATA, (LONG_PTR)c);
        dracula_mounted(c->view, hwnd);
        return TRUE;
    }
    if (!c) return DefWindowProcW(hwnd, msg, wp, lp);

    switch (msg) {
        case WM_NCDESTROY:
            if (c->ticking) KillTimer(hwnd, FRAME_TIMER);
            SetWindowLongPtrW(hwnd, GWLP_USERDATA, 0);
            dracula_unmounted(c->view);
            free(c);
            break;
        case WM_SIZE:
        case WM_DPICHANGED_AFTERPARENT:
            InvalidateRect(hwnd, NULL, FALSE);
            return 0;
        case WM_SHOWWINDOW:
            if (wp) InvalidateRect(hwnd, NULL, FALSE);
            break;
        case WM_ERASEBKGND: return 1;
        case WM_PAINT: {
            PAINTSTRUCT ps;
            HDC dc = BeginPaint(hwnd, &ps);
            paint(hwnd, c, dc);
            EndPaint(hwnd, &ps);
            return 0;
        }
        case WM_PRINTCLIENT:
            paint(hwnd, c, (HDC)wp);
            return 0;
        case WM_TIMER:
            if (wp != FRAME_TIMER) break;
            if (!IsWindowVisible(hwnd)) {
                KillTimer(hwnd, FRAME_TIMER);
                c->ticking = FALSE;
            } else InvalidateRect(hwnd, NULL, FALSE);
            return 0;
        case WM_LBUTTONDOWN:
        case WM_LBUTTONUP:
        case WM_MOUSEMOVE: {
            if (msg == WM_LBUTTONDOWN && IsWindowVisible(hwnd)) {
                SetFocus(hwnd);
                if (child(hwnd) != c) return 0;
                SetCapture(hwnd);
                if (child(hwnd) != c) return 0;
            }
            if (msg == WM_MOUSEMOVE && !c->tracking) {
                TRACKMOUSEEVENT track = {sizeof(track), TME_LEAVE, hwnd, 0};
                c->tracking = TrackMouseEvent(&track);
            }
            if (msg != WM_MOUSEMOVE) c->pressed = msg == WM_LBUTTONDOWN;
            uint32_t kind = msg == WM_MOUSEMOVE ? D_MOVE : (c->pressed ? D_DOWN : D_UP);
            float s = scale_of(hwnd);
            dracula_input(c->view, kind, GET_X_LPARAM(lp) / s, GET_Y_LPARAM(lp) / s,
                          0, 0, 0, modifiers(), "");
            if (msg == WM_LBUTTONUP && GetCapture() == hwnd) ReleaseCapture();
            return 0;
        }
        case WM_MOUSELEAVE:
            c->tracking = FALSE;
            dracula_input(c->view, D_MOVE, -1, -1, 0, 0, 0, 0, "");
            return 0;
        case WM_CAPTURECHANGED:
            if (!c->pressed) return 0; // ReleaseCapture after a normal up
            c->pressed = FALSE;
            dracula_input(c->view, D_CANCEL, 0, 0, 0, 0, 0, 0, "");
            return 0;
        case WM_CANCELMODE:
        case WM_KILLFOCUS:
            c->pressed = FALSE;
            c->high = 0;
            dracula_input(c->view, D_CANCEL, 0, 0, 0, 0, 0, 0, "");
            if (GetCapture() == hwnd) ReleaseCapture();
            return 0;
        case WM_MOUSEWHEEL:
        case WM_MOUSEHWHEEL: {
            POINT pt = {GET_X_LPARAM(lp), GET_Y_LPARAM(lp)};
            if (!ScreenToClient(hwnd, &pt)) break;
            BOOL horizontal = msg == WM_MOUSEHWHEEL;
            UINT units = 0;
            UINT action = horizontal ? SPI_GETWHEELSCROLLCHARS : SPI_GETWHEELSCROLLLINES;
            if (!SystemParametersInfoW(action, 0, &units, 0)) units = horizontal ? 1 : 3;
            int raw = GET_WHEEL_DELTA_WPARAM(wp);
            uint32_t flags = raw % WHEEL_DELTA ? D_WHEEL_PRECISE : D_WHEEL_NOTCH;
            float s = scale_of(hwnd);
            float viewport = 0;
            if (units == WHEEL_PAGESCROLL) {
                RECT bounds;
                if (!GetClientRect(hwnd, &bounds)) break;
                viewport = (horizontal ? bounds.right : bounds.bottom) / s;
                flags |= D_WHEEL_PAGE;
            }
            float delta = wheel_points(raw, units, viewport);
            if (delta != 0.f)
                dracula_input(c->view, D_WHEEL, pt.x / s, pt.y / s, horizontal ? delta : 0,
                              horizontal ? 0 : -delta, flags, modifiers(), "");
            return 0;
        }
        case WM_GETDLGCODE: return DLGC_WANTARROWS | DLGC_WANTTAB | DLGC_WANTCHARS;
        case WM_KEYDOWN: {
            uint32_t key = named_key(wp);
            uint32_t mods = modifiers();
            if (!key && (mods & (D_CTRL | D_OPT)) == D_CTRL) {
                if (wp >= 'A' && wp <= 'Z') key = (uint32_t)wp + 32;
                else if (wp >= '0' && wp <= '9') key = (uint32_t)wp;
            }
            if (!key) break;
            dracula_input(c->view, D_KEY, 0, 0, 0, 0, key, mods, "");
            return 0;
        }
        case WM_IME_COMPOSITION: {
            HIMC ime = ImmGetContext(hwnd);
            if (!ime) break;
            if (lp & GCS_RESULTSTR) composition(c, ime, GCS_RESULTSTR);
            if (lp & GCS_COMPSTR) composition(c, ime, GCS_COMPSTR);
            ImmReleaseContext(hwnd, ime);
            return 0;
        }
        case WM_IME_ENDCOMPOSITION:
            dracula_input(c->view, D_PREEDIT, 0, 0, 0, 0, 0, 0, "");
            break;
        case WM_UNICHAR:
            if (wp == UNICODE_NOCHAR) return TRUE;
            // fall through
        case WM_CHAR:
            character(c, msg, wp);
            return 0;
    }
    return DefWindowProcW(hwnd, msg, wp, lp);
}

int dracula_platform_attach(DraculaView *view, void *parent) {
    if (!parent || GetWindowThreadProcessId((HWND)parent, NULL) != GetCurrentThreadId()) return 0;
    HINSTANCE module = GetModuleHandleW(NULL);
    WNDCLASSEXW cls = {0};
    cls.cbSize = sizeof(cls);
    if (GetClassInfoExW(module, view_class, &cls)) {
        if (cls.lpfnWndProc != view_proc) return 0;
    } else {
        cls.hInstance = module;
        cls.lpfnWndProc = view_proc;
        cls.lpszClassName = view_class;
        cls.hCursor = LoadCursorW(NULL, MAKEINTRESOURCEW(32512));
        if (!RegisterClassExW(&cls)) return 0;
    }
    return CreateWindowExW(0, view_class, L"Dracula", WS_CHILD | WS_VISIBLE | WS_CLIPSIBLINGS | WS_TABSTOP,
                           0, 0, 0, 0, (HWND)parent, NULL, module, view) != NULL;
}

void dracula_platform_detach(DraculaView *view) {
    HWND hwnd = dracula_native(view);
    if (hwnd) DestroyWindow(hwnd);
}

void dracula_platform_invalidate(DraculaView *view) {
    HWND hwnd = dracula_native(view);
    if (hwnd) InvalidateRect(hwnd, NULL, FALSE);
}
