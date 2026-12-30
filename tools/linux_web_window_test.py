#!/usr/bin/env python3
"""Click the Linux bridge, hybrid or SQLite template in its own Xvfb and D-Bus session.

Run with /usr/bin/python3, python3-xlib, xvfb and dbus-daemon. For example:
    python3 tools/linux_web_window_test.py --bridge /path/to/bridge --screenshots /tmp/shots
"""

import argparse
import os
import sqlite3
import struct
import subprocess
import time
import zlib
from contextlib import closing
from pathlib import Path

from Xlib import X, XK, Xatom
from Xlib.protocol import event

from linux_window_test import isolated_display, running


class Window:
    def __init__(self, screen, app, shots):
        self.screen, self.app, self.shots = screen, app, shots
        self.root = screen.screen().root
        self.pid = screen.intern_atom("_NET_WM_PID")
        self.window = self.wait("the application's GTK window", self.owned_window)
        self.window.set_input_focus(X.RevertToParent, X.CurrentTime)
        screen.sync()

    def owned_window(self):
        for window in self.root.query_tree().children:
            pid = window.get_full_property(self.pid, Xatom.CARDINAL)
            if (pid and list(pid.value) == [self.app.pid]
                    and window.get_attributes().map_state == X.IsViewable
                    and window.get_geometry().width >= 400):
                return window
        return None

    def wait(self, name, probe):
        deadline = time.monotonic() + 20
        while time.monotonic() < deadline:
            if self.app.poll() is not None:
                raise RuntimeError(f"App exited with {self.app.returncode} before {name}")
            result = probe()
            if result:
                return result
            time.sleep(0.05)
        raise RuntimeError(f"Timed out waiting for {name}")

    def read(self):
        g = self.window.get_geometry()
        if g.depth not in (24, 32):
            raise RuntimeError(f"Unexpected X11 pixel depth {g.depth}")
        self.w, self.h = g.width, g.height
        frame = self.window.get_image(0, 0, self.w, self.h, X.ZPixmap, 0xFFFFFF)
        self.rgb = memoryview(frame.data).cast("I")

    def save(self, name):
        if self.shots is None:
            return
        self.read()

        def chunk(tag, body):
            return struct.pack(">I", len(body)) + tag + body + struct.pack(">I", zlib.crc32(tag + body))

        # Xvfb uses 32 bits per pixel in both depths. Drop alpha for the PNG.
        rows = bytearray()
        for y in range(self.h):
            line = self.rgb[y*self.w:(y+1)*self.w].cast("B")
            row = bytearray(3 * self.w)
            row[0::3], row[1::3], row[2::3] = line[2::4], line[1::4], line[0::4]
            rows.append(0)
            rows.extend(row)
        header = struct.pack(">IIBBBBB", self.w, self.h, 8, 2, 0, 0, 0)
        with (self.shots / f"{name}.png").open("xb") as out:
            out.write(b"\x89PNG\r\n\x1a\n" + chunk(b"IHDR", header)
                      + chunk(b"IDAT", zlib.compress(rows)) + chunk(b"IEND", b""))

    def click(self, x, y):
        if self.owned_window() != self.window:
            raise RuntimeError("The owned window was removed")
        g = self.window.get_geometry()
        self.screen.xtest_fake_input(X.MotionNotify, root=self.root, x=g.x + x, y=g.y + y)
        self.screen.sync()
        if self.root.query_pointer().child != self.window:
            raise RuntimeError("Pointer missed the owned GTK window")
        self.screen.xtest_fake_input(X.ButtonPress, 1)
        self.screen.xtest_fake_input(X.ButtonRelease, 1)
        self.screen.sync()

    def close(self):
        close = self.screen.intern_atom("WM_DELETE_WINDOW")
        if close not in self.window.get_wm_protocols():
            raise RuntimeError("App did not advertise WM_DELETE_WINDOW")
        self.window.send_event(event.ClientMessage(
            window=self.window.id, client_type=self.screen.intern_atom("WM_PROTOCOLS"),
            data=(32, [close, X.CurrentTime, 0, 0, 0])))
        self.screen.flush()
        code = self.app.wait(timeout=10)
        if code:
            raise RuntimeError(f"App failed to close normally, exit {code}")

    def primary(self, upper):
        # Both templates use a single native, purple primary button.
        xs, ys = [], []
        for y in (range(0, self.h // 2, 2) if upper else range(self.h // 2, self.h, 2)):
            for x in range(0, self.w, 2):
                rgb = self.rgb[y*self.w + x]
                b, g, r = rgb & 255, rgb >> 8 & 255, rgb >> 16 & 255
                if b > r + 45 and b > g + 60:
                    xs.append(x)
                    ys.append(y)
        if len(xs) > 300 and 22 <= max(ys) - min(ys) <= 44:
            return (min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2
        return None


def bridge(win):
    def controls():
        win.read()
        return win.primary(upper=True)

    add_x, add_y = win.wait("the native counter", controls)
    web_y = add_y + 92  # centers of the 90-point native row and 94-point WebView

    def counters():
        win.read()
        # Read the trailing digits of "Blood · 0" and "Web · 0" independently.
        # Exclude the buttons, focus animations and fixed text on the far left.
        def mask(y):
            return bytes((win.rgb[row*win.w + x] & 255) < 150
                         for row in range(y - 17, y + 17) for x in range(64, 150))
        pair = mask(add_y), mask(web_y)
        # An unmapped WebKit texture can be entirely black on the first frame.
        if all(10 < sum(glyph) < 300 for glyph in pair):
            return pair
        return None

    def changed(previous):
        now = counters()
        if now and all(sum(a != b for a, b in zip(old, new)) > 8 for old, new in zip(previous, now)):
            return now
        return None

    def reset():
        # The footer fills the space under the page, even after a resize.
        win.click(54, (add_y + 139 + win.h) // 2)
        win.wait("both original zero glyphs after Reset", lambda: counters() == zero)

    zero = win.wait("initial values from Blood and WebKit", counters)
    win.click(add_x, add_y)
    one = win.wait("both counters after the native increment", lambda: changed(zero))
    win.click(win.w - 180, web_y)
    two = win.wait("both counters after the WebView increment", lambda: changed(one))
    if any(a == b for a, b in zip(two, zero)):
        raise RuntimeError("Increment restored the original value")
    win.save("bridge")
    reset()

    # Move the button beyond the previous WebView bounds. A stale viewport
    # or mouse hit region must fail even when the native layer has resized.
    width, height = win.w + 220, win.h + 80
    win.window.configure(width=width, height=height)
    win.screen.sync()

    def resized():
        button = controls()
        if (win.w, win.h) == (width, height) and button and button[0] > add_x + 180:
            ink = sum((win.rgb[y*width + x] & 255) < 135
                      for y in range(web_y - 10, web_y + 10) for x in range(width - 100, width - 40))
            if ink > 25:
                return button
        return None

    new_add = win.wait("native and web controls at the new width", resized)
    win.click(width - 180, web_y)
    win.wait("both ones after a resized web click", lambda: counters() == one)
    win.click(*new_add)
    win.wait("both twos after a resized native click", lambda: counters() == two)
    win.save("bridge-resized")
    reset()


def hybrid(win):
    # The script-disabled HTML chart animates its bars. Require the expected
    # relative widths as well as their count to distinguish the native fallback
    # and intermediate animation states from completed replies.
    def chart(target):
        win.read()
        button = win.primary(upper=False)
        if not button:
            return None
        widths = []
        previous = -2
        for y in range(80, button[1] - 25):
            bar = 0
            for rgb in win.rgb[y*win.w:(y+1)*win.w:2]:
                b, g, r = rgb & 255, rgb >> 8 & 255, rgb >> 16 & 255
                if g > r + 55 and b > r + 45:
                    bar += 2
            if bar > 30:
                if y != previous + 1:
                    widths.append(0)
                widths[-1] = max(widths[-1], bar)
                previous = y
        # Full-width bar spans the grid minus side padding, labels, totals and gaps.
        track = win.w - (2 * 26 + 78 + 30 + 2 * 10)
        if len(widths) == len(target) and abs(max(widths) - track) <= 2:
            if all(abs(width/max(widths) - value/max(target)) < 0.035 for width, value in zip(widths, target)):
                return button
        return None

    daily = [8, 11, 7, 13, 9]
    compare = win.wait("five daily HTML bars and OpenUI action", lambda: chart(daily))
    win.save("hybrid")
    win.click(*compare)
    back = win.wait("two weekly HTML bars and ChatKit action", lambda: chart([40, 48]))
    win.save("hybrid-weekly")
    win.click(*back)
    win.wait("five daily bars after switching back", lambda: chart(daily))


def sqlite(win):
    # Use the normal production entry point. Check writes independently
    # through SQLite, including the database location chosen at startup.
    root = Path(os.environ["XDG_DATA_HOME"]) / "Dracula"
    path, = root.glob("app-DraculaNotes-*/notes.db")
    note = "pick up oranges"

    def saved(archived):
        with closing(sqlite3.connect(path.as_uri() + "?mode=ro", uri=True, timeout=1)) as connection:
            return connection.execute("SELECT body, archived FROM notes").fetchall() == [(note, archived)]

    def editor():
        win.read()
        return win.primary(upper=True)

    def visible_row(y):
        win.read()
        # Require ink from both the first note and its WebKit action.
        def ink(start, end):
            return sum((win.rgb[j * win.w + i] & 255) < 190
                       for j in range(y - 10, y + 10) for i in range(start, end))
        return ink(24, 170) > 50 and ink(win.w - 100, win.w - 24) > 30

    save_x, save_y = win.wait("the native note editor", editor)
    win.click(76, save_y)
    for char in note:
        code = win.screen.keysym_to_keycode(XK.string_to_keysym("space" if char == " " else char))
        win.screen.xtest_fake_input(X.KeyPress, code)
        win.screen.xtest_fake_input(X.KeyRelease, code)
    win.screen.sync()
    win.click(save_x, save_y)
    win.wait("typed note in the app database", lambda: saved(0))
    row_y = save_y + 68
    win.wait("note and Archive in WebKit", lambda: visible_row(row_y))
    win.save("sqlite-notes")
    win.click(win.w - 58, row_y)
    win.wait("archive from WebKit", lambda: saved(1))
    win.click(65, win.h - 28)
    # The composer and its gap disappear when the archive is open.
    restore_y = row_y - 54
    win.wait("archived note and Restore", lambda: not editor() and visible_row(restore_y))
    win.save("sqlite-archive")
    win.click(win.w - 58, restore_y)
    win.wait("restore from WebKit", lambda: saved(0))
    win.click(65, win.h - 28)
    win.wait("restored note in the editor", lambda: editor() and visible_row(row_y))


if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__)
    mode = parser.add_mutually_exclusive_group(required=True)
    mode.add_argument("--bridge", type=Path)
    mode.add_argument("--hybrid", type=Path)
    mode.add_argument("--sqlite", type=Path)
    parser.add_argument("--screenshots", type=Path, help="Write new PNGs to this directory.")
    args = parser.parse_args()
    binary = (args.bridge or args.hybrid or args.sqlite).resolve(strict=True)
    test = bridge if args.bridge else hybrid if args.hybrid else sqlite
    if args.screenshots:
        args.screenshots.mkdir(parents=True, exist_ok=True)
    with isolated_display() as display:
        if args.sqlite:
            os.environ["XDG_DATA_HOME"] = str(Path(os.environ["XDG_RUNTIME_DIR"]) / "Private notes")
        os.environ.update(GDK_SCALE="1", GDK_DPI_SCALE="1", GSK_RENDERER="cairo", GTK_A11Y="none",
                          WEBKIT_DISABLE_DMABUF_RENDERER="1")
        with running(["dbus-daemon", "--session", "--nofork", "--print-address=1"],
                     stdout=subprocess.PIPE, text=True) as bus:
            address = bus.stdout.readline().strip()
            if not address:
                raise RuntimeError("Could not start private D-Bus session")
            os.environ["DBUS_SESSION_BUS_ADDRESS"] = address
            with running([binary], cwd=binary.parent) as app:
                target = Window(display, app, args.screenshots)
                try:
                    test(target)
                except Exception:
                    if app.poll() is None:
                        target.save(test.__name__ + "-failure")
                    raise
                target.close()
    print(f"Linux {test.__name__} passed native clicks, WebKit rendering and a clean close.")
