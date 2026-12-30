#!/usr/bin/env python3
"""Test the installed Counter Desk executable on an isolated X11 display.

Ubuntu packages: xvfb and python3-xlib. Run with /usr/bin/python3 and an
absolute executable path. No window manager or desktop session is required.
"""

import os
import secrets
import select
import socket
import struct
import subprocess
import sys
import tempfile
import time
from contextlib import contextmanager
from pathlib import Path

from Xlib import X, Xatom, display, xauth
from Xlib.protocol import event


@contextmanager
def running(command, **options):
    child = subprocess.Popen(command, **options)
    try:
        yield child
    finally:
        if child.poll() is None:
            child.terminate()
            try:
                child.wait(timeout=5)
            except subprocess.TimeoutExpired:
                child.kill()
                child.wait()


@contextmanager
def isolated_display():
    # Xvfb chooses an unused display and reports its number through a private
    # pipe. Never direct synthetic input at the caller's existing desktop.
    with tempfile.TemporaryDirectory(prefix="dracula-x11-") as folder:
        authority = Path(folder) / "Xauthority"
        fields = (socket.gethostname().encode(), b"", b"MIT-MAGIC-COOKIE-1", secrets.token_bytes(16))
        authority.write_bytes(struct.pack(">H", xauth.FamilyLocal) + b"".join(
            struct.pack(">H", len(field)) + field for field in fields
        ))
        read_fd, write_fd = os.pipe()
        with os.fdopen(read_fd, "rb") as ready, os.fdopen(write_fd, "wb") as notify:
            with running(["Xvfb", "-displayfd", str(write_fd), "-nolisten", "tcp",
                          "-auth", str(authority), "-screen", "0", "1024x768x24"],
                         pass_fds=(write_fd,)) as server:
                notify.close()
                if not select.select([ready], [], [], 12)[0]:
                    raise RuntimeError("Xvfb startup timed out")
                number = ready.readline().strip()
                if not number.isdigit() or server.poll() is not None:
                    raise RuntimeError("Xvfb failed to start")
                os.environ.update(DISPLAY=":" + number.decode(), XAUTHORITY=str(authority),
                                  XDG_RUNTIME_DIR=folder, GDK_BACKEND="x11")
                os.environ.pop("WAYLAND_DISPLAY", None)
                os.environ.pop("WAYLAND_SOCKET", None)
                screen = display.Display()
                try:
                    if not screen.has_extension("XTEST"):
                        raise RuntimeError("Xvfb lacks XTEST")
                    yield screen
                finally:
                    screen.close()


def wait_for(app, description, probe):
    deadline = time.monotonic() + 15
    while time.monotonic() < deadline:
        if app.poll() is not None:
            raise RuntimeError(f"Counter Desk exited with {app.returncode} before {description}")
        result = probe()
        if result is not None:
            return result
        time.sleep(0.04)
    raise RuntimeError(f"Timed out waiting for {description}")


def exercise(binary, screen, app, title):
    root = screen.screen().root
    pid_atom = screen.intern_atom("_NET_WM_PID")

    def owned_window():
        for window in root.query_tree().children:
            pid = window.get_full_property(pid_atom, Xatom.CARDINAL)
            if pid and list(pid.value) == [app.pid] and window.get_wm_name() == title:
                if window.get_attributes().map_state == X.IsViewable:
                    return window
        return None

    window = wait_for(app, "the counter window", owned_window)
    geometry = window.get_geometry()
    w, h = geometry.width, geometry.height
    if (w, h, geometry.depth) != (320, 190, 24):
        raise RuntimeError(f"Unexpected window geometry {w}×{h} at depth {geometry.depth}")

    def pixels(x, y, width, height):
        data = window.get_image(x, y, width, height, X.ZPixmap, 0xFFFFFF).data
        return memoryview(data).cast("I")

    def plus_button():
        # Find the light theme's purple background in the lower right.
        frame = pixels(0, 0, w, h)
        points = []
        for y in range(h // 2, h):
            for x in range(w // 2, w):
                rgb = frame[y * w + x]
                blue, green, red = rgb & 255, rgb >> 8 & 255, rgb >> 16 & 255
                if blue > red + 45 and blue > green + 55:
                    points.append((x, y))
        if len(points) > 800:
            xs, ys = zip(*points)
            return (min(xs) + max(xs)) // 2, (min(ys) + max(ys)) // 2, min(ys)
        return None

    plus_x, button_y, top = wait_for(app, "rendered controls", plus_button)
    window.set_input_focus(X.RevertToParent, X.CurrentTime)
    screen.sync()

    # Read only the number, never the focus ring, hover or pressed animation.
    def digit():
        region = pixels(w // 2 - 18, top - 42, 36, 34)
        return bytes((value & 255) < 150 for value in region)

    def visible_digit():
        current = digit()
        return current if sum(current) > 15 else None

    zero = wait_for(app, "visible counter text", visible_digit)

    def click(x):
        if owned_window() != window:
            raise RuntimeError("The owned window was removed")
        screen.xtest_fake_input(X.MotionNotify, root=root, x=geometry.x + x, y=geometry.y + button_y)
        screen.sync()
        if root.query_pointer().child != window:
            raise RuntimeError("Pointer missed the owned counter window")
        screen.xtest_fake_input(X.ButtonPress, 1)
        screen.xtest_fake_input(X.ButtonRelease, 1)
        screen.sync()

    def changed(previous):
        current = digit()
        if sum(current) > 15 and sum(a != b for a, b in zip(current, previous)) >= 15:
            return current
        return None

    click(plus_x)
    one = wait_for(app, "first increment", lambda: changed(zero))
    click(plus_x)
    two = wait_for(app, "second increment", lambda: changed(one))
    if two == zero:
        raise RuntimeError("Second increment unexpectedly restored the initial glyph")
    for expected in one, zero:
        click(w - 1 - plus_x)
        wait_for(app, "previous digit after decrement", lambda: True if digit() == expected else None)

    close = screen.intern_atom("WM_DELETE_WINDOW")
    if close not in window.get_wm_protocols():
        raise RuntimeError("Counter did not advertise WM_DELETE_WINDOW")
    window.send_event(event.ClientMessage(window=window.id, client_type=screen.intern_atom("WM_PROTOCOLS"),
                                          data=(32, [close, X.CurrentTime, 0, 0, 0])))
    screen.flush()
    code = app.wait(timeout=10)
    if code:
        raise RuntimeError(f"Counter failed to close normally, exit {code}")
    print(f"{binary.name} passed {w}×{h} X11 rendering, four mouse clicks, digit round trip and clean exit.")


if __name__ == "__main__":
    if len(sys.argv) not in (2, 3) or not Path(sys.argv[1]).is_absolute():
        sys.exit(f"usage: {sys.argv[0]} /absolute/path/to/counter [title]")
    executable = Path(sys.argv[1])
    with isolated_display() as connection, running([executable], cwd=executable.parent) as process:
        exercise(executable, connection, process, sys.argv[2] if len(sys.argv) == 3 else executable.name)
