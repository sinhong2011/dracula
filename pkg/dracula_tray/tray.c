#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
#ifdef __APPLE__
#include <TargetConditionals.h>
#endif

#ifdef _WIN32
#define WIN32_LEAN_AND_MEAN
#define UNICODE
#include <windows.h>
#include <shellapi.h>
#include <string.h>

enum { ICON_MESSAGE = WM_APP + 1, SHOW = 1, QUIT = 2, LABEL_CAP = 128 };

typedef struct {
    NOTIFYICONDATAW icon;
    WCHAR show[LABEL_CAP], quit[LABEL_CAP];
    UINT restart, pending;
    bool version4;
} Tray;

// The UI thread already runs a message loop. No worker, cross-thread callback
// or pointer into Blood-managed memory survives a call to open.
static _Thread_local Tray tray;

static bool label(WCHAR *out, const uint8_t *text, size_t bytes) {
    if (!bytes || bytes > 3 * (LABEL_CAP - 1) || memchr(text, 0, bytes)) return false;
    int count = MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS,
                                    (const char *)text, (int)bytes, out, LABEL_CAP - 1);
    out[count] = 0;
    return count > 0;
}

bool dracula_tray_supported(void) { return true; }

bool dracula_tray_valid_label(const uint8_t *text, size_t bytes) {
    WCHAR out[LABEL_CAP];
    return label(out, text, bytes);
}

static bool install(void) {
    if (!Shell_NotifyIconW(NIM_ADD, &tray.icon)) return false;
    tray.icon.uVersion = NOTIFYICON_VERSION_4;
    tray.version4 = Shell_NotifyIconW(NIM_SETVERSION, &tray.icon) != 0;
    return true;
}

static UINT menu(HWND owner, WPARAM anchor) {
    POINT point;
    // The review runner sends a deterministic anchor to its own hidden owner.
    // Ordinary clicks still open at the user's cursor and activate the owner.
    WCHAR mode[2];
    bool review = GetEnvironmentVariableW(L"DRACULA_UI_REVIEW", mode, 2) == 1 && mode[0] == L'1';
    if (review) {
        point.x = (short)LOWORD(anchor);
        point.y = (short)HIWORD(anchor);
    } else if (!GetCursorPos(&point)) return 0;
    HMENU popup = CreatePopupMenu();
    if (!popup) return 0;
    UINT command = 0;
    if (AppendMenuW(popup, MF_STRING, SHOW, tray.show) &&
        AppendMenuW(popup, MF_STRING, QUIT, tray.quit)) {
        if (!review) SetForegroundWindow(owner);
        command = TrackPopupMenu(popup, TPM_RETURNCMD | TPM_NONOTIFY | TPM_RIGHTBUTTON,
                                 point.x, point.y, 0, owner, NULL);
        PostMessageW(owner, WM_NULL, 0, 0);
    }
    DestroyMenu(popup);
    return command;
}

static LRESULT CALLBACK receive(HWND hwnd, UINT message, WPARAM wp, LPARAM lp) {
    if (tray.restart && message == tray.restart) {
        install();
        return 0;
    }
    if (message == WM_CLOSE) {
        tray.pending = QUIT;
        return 0;
    }
    if (message == ICON_MESSAGE) {
        UINT event = LOWORD(lp), command = 0;
        if (event == NIN_SELECT || event == NIN_KEYSELECT || event == WM_LBUTTONUP)
            command = SHOW;
        if (event == (tray.version4 ? WM_CONTEXTMENU : WM_RBUTTONUP))
            command = menu(hwnd, wp);
        if (command && tray.pending != QUIT) tray.pending = command;
        return 0;
    }
    return DefWindowProcW(hwnd, message, wp, lp);
}

void dracula_tray_close(void) {
    if (!tray.icon.hWnd) return;
    Shell_NotifyIconW(NIM_DELETE, &tray.icon);
    DestroyWindow(tray.icon.hWnd);
    tray = (Tray){0};
}

bool dracula_tray_open(const uint8_t *title, size_t title_len,
                       const uint8_t *show, size_t show_len,
                       const uint8_t *quit, size_t quit_len) {
    if (tray.icon.hWnd || !label(tray.icon.szTip, title, title_len) ||
        !label(tray.show, show, show_len) || !label(tray.quit, quit, quit_len)) return false;

    HINSTANCE app = GetModuleHandleW(NULL);
    WNDCLASSW wc = { .lpfnWndProc = receive, .hInstance = app, .lpszClassName = L"Dracula.Tray.v1" };
    if (!RegisterClassW(&wc) && GetLastError() != ERROR_CLASS_ALREADY_EXISTS) return false;

    // A hidden top-level window receives Explorer's TaskbarCreated broadcast.
    // A message-only window would miss it.
    HWND owner = CreateWindowExW(WS_EX_TOOLWINDOW, wc.lpszClassName, L"", WS_POPUP,
                                 0, 0, 0, 0, NULL, NULL, app, NULL);
    if (!owner) return false;
    tray.restart = RegisterWindowMessageW(L"TaskbarCreated");
    tray.icon.cbSize = sizeof tray.icon;
    tray.icon.hWnd = owner;
    tray.icon.uID = 1;
    tray.icon.uFlags = NIF_TIP | NIF_SHOWTIP | NIF_ICON | NIF_MESSAGE;
    tray.icon.uCallbackMessage = ICON_MESSAGE;
    // Blood packages an optional .ico as icon group 1. LoadIconW handles are shared.
    tray.icon.hIcon = LoadIconW(app, MAKEINTRESOURCEW(1));
    if (!tray.icon.hIcon) tray.icon.hIcon = LoadIconW(NULL, IDI_APPLICATION);
    if (install()) return true;
    dracula_tray_close();
    return false;
}

uint32_t dracula_tray_poll(void) {
    // Also work in a tray-only loop. Never drain the application's own events.
    MSG msg;
    while (tray.icon.hWnd && PeekMessageW(&msg, tray.icon.hWnd, 0, 0, PM_REMOVE)) {
        if (msg.message == WM_QUIT) {
            PostQuitMessage((int)msg.wParam);
            tray.pending = QUIT;
            break;
        }
        DispatchMessageW(&msg);
    }
    UINT event = tray.pending;
    tray.pending = 0;
    return event;
}
#elif !defined(__APPLE__) || !TARGET_OS_OSX
// Unsupported desktop hosts keep the same ABI so callers can explicitly branch.
bool dracula_tray_supported(void) { return false; }
bool dracula_tray_valid_label(const uint8_t *p, size_t n) { (void)p; (void)n; return false; }
bool dracula_tray_open(const uint8_t *t, size_t tn, const uint8_t *s, size_t sn,
                       const uint8_t *q, size_t qn) {
    (void)t; (void)tn; (void)s; (void)sn; (void)q; (void)qn;
    return false;
}
uint32_t dracula_tray_poll(void) { return 0; }
void dracula_tray_close(void) {}
#endif
