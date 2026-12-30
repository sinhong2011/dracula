"""Drive the real Dracula tray through the launched app's Windows message loop."""

from subprocess import Popen, TimeoutExpired
from time import monotonic, sleep

import desktop_windows as win
from desktop import TRAY_STEPS


_ICON_MESSAGE, _NIN_SELECT = 0x8001, 0x0400
_WM_KEYDOWN, _DOWN, _UP, _ENTER = 0x0100, 0x28, 0x26, 0x0D


def _post(process, hwnd, message, wp=0, lp=0):
    if not win._post(process, hwnd, message, wp, lp):
        raise RuntimeError("Cannot post to the preview window")


def _select(process, owner, quit_app):
    if win._MENU in win._windows(process):
        raise RuntimeError("The preview already has an open popup")
    popup = win._open_menu(process, owner)
    if not win._owns(process, owner) or win._pid(owner, None) != win._pid(popup, None):
        raise RuntimeError("Popup does not belong to the tray owner thread")
    # TrackPopupMenu starts without a selection. Down selects the first item
    # (Show) and Up the last (Quit). Both messages go only to this popup.
    for key in (_UP if quit_app else _DOWN, _ENTER):
        if win._windows(process).get(win._MENU) != popup:
            raise RuntimeError("Tray popup closed before selection")
        _post(process, popup, _WM_KEYDOWN, key, 1)


def _observe(process, main, expected):
    if expected == "exited":
        try:
            code = process.wait(timeout=3)
        except TimeoutExpired:
            return "timeout", "Tray Quit did not end the preview"
        if code != 0:
            return "error", f"Tray Quit returned exit code {code}"
        return "exited", ""

    deadline = monotonic() + 2
    hidden_since = None
    while monotonic() < deadline:
        if process.poll() is not None:
            return "exited", f"Preview exited early with code {process.returncode}"
        if not win._owns(process, main):
            return "missing", "Original Blood window was destroyed or replaced"
        # A minimized window can retain WS_VISIBLE. It counts as neither
        # restored nor hidden in the tray.
        if win._minimized(main):
            hidden_since = None
        elif win._visible(main):
            if expected == "visible":
                return expected, ""
            hidden_since = None
        elif expected == "hidden":
            # DestroyWindow can clear WS_VISIBLE before destroying the HWND.
            # Require a retained hidden window, not that transitional state.
            hidden_since = hidden_since or monotonic()
            if monotonic() - hidden_since >= .1:
                return expected, ""
        sleep(.02)
    return "timeout", f"Original Blood window did not become {expected}"


def interact(process: Popen, screen: dict) -> list[dict]:
    """Keep each completed observation and the first failure. Cleanup is external."""
    records = []
    main = owner = None
    for action, expected in TRAY_STEPS:
        start = monotonic()
        try:
            if action == "open":
                main = win._find(process, win._MAIN, start + 6)
            elif action in ("close", "close-again"):
                _post(process, main, win.WM_CLOSE)
            else:
                if action == "icon":
                    owner = win._windows(process).get(win._TRAY)
                if not win._owns(process, owner):
                    raise RuntimeError("Missing Dracula tray owner")
                if action == "icon":
                    # NOTIFYICON_VERSION_4 packs the icon ID above the event.
                    _post(process, owner, _ICON_MESSAGE, 0, (1 << 16) | _NIN_SELECT)
                else:
                    _select(process, owner, action == "menu-quit")
            observed, detail = _observe(process, main, expected)
        except (OSError, RuntimeError) as exc:
            if process.poll() is not None:
                observed = "error" if expected == "exited" else "exited"
                detail = f"Preview exited before {action} completed (code {process.returncode})"
            elif not main or (action in ("icon", "menu-show", "menu-quit") and not win._owns(process, owner)):
                observed, detail = "missing", str(exc)
            else:
                observed, detail = "error", str(exc)
        record = {"action": action, "observed": observed, "ms": round((monotonic() - start) * 1000)}
        records.append(record)
        if detail:
            record["detail"] = detail
            break
    return records
