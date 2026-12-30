"""Capture only the Blood top-level window or native popup belonging to a preview."""

import ctypes as ct
from ctypes import wintypes as wt
import struct
from pathlib import Path
from queue import Queue
from subprocess import Popen
from threading import Thread
from time import monotonic, sleep

try:
    from PIL import Image
except ImportError as exc:
    raise RuntimeError("Windows desktop capture requires Pillow. Install with python -m pip install Pillow") from exc


user = ct.WinDLL("user32", use_last_error=True)
gdi = ct.WinDLL("gdi32", use_last_error=True)
P = ct.c_void_p
UINT, BOOL, HWND = wt.UINT, wt.BOOL, wt.HWND
_VISITOR = ct.WINFUNCTYPE(BOOL, HWND, wt.LPARAM)
_MAIN = "BloodUiWindowClass"
_TRAY = "Dracula.Tray.v1"
_MENU = "#32768"
WM_CANCELMODE, WM_CLOSE = 0x1F, 0x10


def _api(lib, name, result, *args):
    func = getattr(lib, name)
    func.argtypes, func.restype = args, result
    return func


_enum = _api(user, "EnumWindows", BOOL, _VISITOR, wt.LPARAM)
_pid = _api(user, "GetWindowThreadProcessId", wt.DWORD, HWND, ct.POINTER(wt.DWORD))
_class = _api(user, "GetClassNameW", ct.c_int, HWND, wt.LPWSTR, ct.c_int)
_rect = _api(user, "GetWindowRect", BOOL, HWND, ct.POINTER(wt.RECT))
_visible = _api(user, "IsWindowVisible", BOOL, HWND)
_affinity = _api(user, "GetWindowDisplayAffinity", BOOL, HWND, ct.POINTER(wt.DWORD))
_dpi = _api(user, "SetThreadDpiAwarenessContext", P, P)
_get_dpi = _api(user, "GetDpiForWindow", UINT, HWND)
_post_msg = _api(user, "PostMessageW", BOOL, HWND, UINT, wt.WPARAM, wt.LPARAM)
_print = _api(user, "PrintWindow", BOOL, HWND, wt.HDC, UINT)
_new_dc = _api(gdi, "CreateCompatibleDC", P, P)
_delete_dc = _api(gdi, "DeleteDC", BOOL, P)
_dib = _api(gdi, "CreateDIBSection", P, P, P, UINT, ct.POINTER(P), P, wt.DWORD)
_select = _api(gdi, "SelectObject", P, P, P)
_delete = _api(gdi, "DeleteObject", BOOL, P)
_flush = _api(gdi, "GdiFlush", BOOL)


def _owns(process, hwnd):
    pid = wt.DWORD()
    return (hwnd and process.poll() is None and _pid(hwnd, ct.byref(pid))
            and pid.value == process.pid)


def _windows(process):
    windows = {}

    @_VISITOR
    def visit(hwnd, _):
        if _owns(process, hwnd):
            name = ct.create_unicode_buffer(64)
            _class(hwnd, name, len(name))
            if name.value in (_MAIN, _TRAY, _MENU) and (name.value == _TRAY or _visible(hwnd)):
                windows.setdefault(name.value, hwnd)
        return True

    _enum(visit, 0)
    return windows


def _post(process, hwnd, message, wp=0, lp=0):
    return _owns(process, hwnd) and _post_msg(hwnd, message, wp, lp)


def close(process: Popen):
    """Prefer the tray's quit command. Closing its main window may only hide it."""
    windows = _windows(process)
    if _MENU in windows:
        _post(process, windows[_MENU], WM_CANCELMODE)
        _post(process, windows.get(_TRAY), WM_CANCELMODE)
    _post(process, windows.get(_TRAY) or windows.get(_MAIN), WM_CLOSE)


def _find(process, kind, deadline):
    while monotonic() < deadline:
        if process.poll() is not None:
            raise RuntimeError(f"Desktop preview exited early ({process.returncode})")
        window = _windows(process).get(kind)
        if window:
            return window
        sleep(.04)
    raise RuntimeError(f"No {kind} window found in preview process")


def _bounds(process, hwnd):
    r = wt.RECT()
    if not _owns(process, hwnd) or not _rect(hwnd, ct.byref(r)):
        raise RuntimeError("Preview window disappeared")
    if not 0 < (r.right - r.left) * (r.bottom - r.top) <= 32_000_000:
        raise RuntimeError("Invalid preview window size")
    return r


def _print_window(process, hwnd):
    r = _bounds(process, hwnd)
    affinity = wt.DWORD()
    if _affinity(hwnd, ct.byref(affinity)) and affinity.value:
        raise RuntimeError("Cannot review a window with screen sharing protection enabled")
    width, height = r.right - r.left, r.bottom - r.top
    # A top-down 32bpp DIB in a private memory DC. No screen DC or desktop fallback.
    header = struct.pack("<IiiHHIIiiII", 40, width, -height, 1, 32, 0, 0, 0, 0, 0, 0)
    dc, bits = _new_dc(None), P()
    if not dc:
        raise ct.WinError(ct.get_last_error())
    bitmap = old = None
    try:
        bitmap = _dib(dc, header, 0, ct.byref(bits), None, 0)
        if not bitmap or not bits:
            raise ct.WinError(ct.get_last_error())
        old = _select(dc, bitmap)
        if not old:
            raise ct.WinError(ct.get_last_error())
        if _owns(process, hwnd) and _print(hwnd, dc, 2):  # PW_RENDERFULLCONTENT
            _flush()
            return Image.frombytes("RGB", (width, height), ct.string_at(bits, width * height * 4),
                                   "raw", "BGRX")
    finally:
        if old:
            _select(dc, old)
        if bitmap:
            _delete(bitmap)
        _delete_dc(dc)


def _open_menu(process, owner):
    # ICON_MESSAGE (NOTIFYICON_VERSION_4) carries the tray icon ID and anchor.
    main = _windows(process).get(_MAIN)
    x, y = 80, 80
    if main:
        rect = _bounds(process, main)
        x, y = rect.left + 48, rect.top + 56
    wp = (x & 0xFFFF) | ((y & 0xFFFF) << 16)
    if not _post(process, owner, 0x8001, wp, (1 << 16) | 0x007B):
        raise RuntimeError("Could not open the preview tray menu")
    try:
        return _find(process, _MENU, monotonic() + 1.5)
    except RuntimeError:
        # An older shell may have rejected NOTIFYICON_VERSION_4. In this
        # case tray.c expects WM_RBUTTONUP instead of WM_CONTEXTMENU.
        if not _post(process, owner, 0x8001, wp, 0x0205):
            raise
        return _find(process, _MENU, monotonic() + 1.5)


def _painted(image, menu, dpi):
    # A successful PrintWindow can still yield only the nonclient border,
    # caption or empty menu background while Windows animates the popup.
    w, h = image.size
    inset = min(4 if menu else round(12 * dpi / 96), w // 6, h // 6)
    top = inset if menu else min(round(40 * dpi / 96), h // 3)
    body = image.crop((inset, top, w - inset, h - inset))
    return any(hi - lo >= 24 for lo, hi in body.getextrema())


def _frame(process, menu):
    owner = None
    hwnd = _find(process, _TRAY if menu else _MAIN, monotonic() + 6)
    try:
        if menu:
            owner = hwnd
            sleep(.25)  # Let the main window finish opening before tracking a popup.
            hwnd = _open_menu(process, owner)
        sleep(.45)
        dpi = _get_dpi(hwnd) or 96
        previous = None
        for _ in range(12):
            image = _print_window(process, hwnd)
            if image is not None and _painted(image, menu, dpi):
                if image == previous and _owns(process, hwnd):
                    return image
                previous = image
            else:
                previous = None
            sleep(.09)
        raise RuntimeError("PrintWindow did not produce a stable, painted preview")
    finally:
        if owner:
            if hwnd != owner:
                _post(process, hwnd, WM_CANCELMODE)
            _post(process, owner, WM_CANCELMODE)


def capture(process: Popen, screen: dict, dest: Path) -> dict:
    """Bound PrintWindow's synchronous wait even if the app stops dispatching."""
    outcome = Queue()

    def render():
        _dpi(-4)  # PER_MONITOR_AWARE_V2 only on this disposable capture thread
        try:
            outcome.put(_frame(process, screen["surface"] == "tray-menu"))
        except Exception as exc:
            outcome.put(exc)

    worker = Thread(target=render, daemon=True)
    worker.start()
    worker.join(12)
    if worker.is_alive():
        raise RuntimeError("Desktop capture timed out waiting for the preview window")
    image = outcome.get_nowait()
    if isinstance(image, Exception):
        raise image
    with dest.open("xb") as out:
        image.save(out, format="PNG")
    return {"width": image.width, "height": image.height}
