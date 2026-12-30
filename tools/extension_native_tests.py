"""Build and test the same C entry points as Blood, using a disposable host ID.

    python tools/extension_native_tests.py  # Windows x64 Developer PowerShell with LLVM
    python3 tools/extension_native_tests.py # macOS with Xcode command line tools
"""

import ctypes as c
import os
from pathlib import Path
import subprocess
import sys
import tempfile
from uuid import uuid4

WIN = sys.platform == "win32"
SOURCE = Path(__file__).resolve().parents[1] / "pkg/dracula_web/extensions.c"
# Public .NET ECDsa P-256 test vector over the exact UTF-8 bytes of "Dracula".
KEY = (b"04268710c7a89a8ffdce900ab6eb28e120eb16f108e88741c025c3d2da5b4ca2f7"
       b"530b009f83c3fb53426c4f2824f977056b2b2cb6be5ddfd783a8e23d243a33ff")
SIG = (b"20aec041cc071769f5fdde6e13ba2797c893f262f634dac97495b1dd4de9f882"
       b"d0cef26efa2691a1aa2effd1f44929c8cdcdeb2342545594665866d9e7ff994d")
IDENT = b"org.example.word-count"
ERROR = 2**64 - 1
LIMIT = 131072


def ffi(lib, name, nargs, result):
    call = getattr(lib, "dracula_web_ext_" + name)
    call.argtypes = [c.c_char_p, c.c_uint64] * nargs
    call.restype = result
    return lambda *args: call(*(arg for x in args for arg in (x, len(x))))


def worker(libpath, host, value):
    lib = c.CDLL(str(libpath))
    save = ffi(lib, "save", 4, c.c_uint32)
    return save(host, IDENT, b"first", value)


def test_record(lib, libpath, directory, host):
    load = ffi(lib, "load", 3, c.c_uint64)
    save = ffi(lib, "save", 4, c.c_uint32)
    out = c.create_string_buffer(LIMIT)
    tiny = c.create_string_buffer(4)
    for bad in [b"", b"host", b"foo.BAR", b"../bad", b"foo..bar", b".foo", b"foo.",
                b"x.-a", b"x.x-", b"x/.y", b"x.\0y", b"a." + b"x" * 64, b"x." * 48 + b"x"]:
        assert load(host, bad, out) == ERROR
        assert save(bad, IDENT, b"", b"bad") == 0
    assert load(host, IDENT, out) == 0
    assert save(host, IDENT, b"", b"first") == 1
    assert load(host, IDENT, tiny) == ERROR
    assert save(host, IDENT, b"", b"stale") == 0
    assert save(host, IDENT, b"first", b"") == 0
    assert save(host, IDENT, b"first", b"x" * (LIMIT + 1)) == 0
    assert load(host, IDENT, out) == 5 and out.value == b"first"
    assert load(host, b"org.other", out) == 0
    assert load(host + b".other", IDENT, out) == 0
    # Independent processes racing a stale activation must have one winner.
    jobs = [subprocess.Popen([sys.executable, __file__, str(libpath), host.decode(), str(i)])
            for i in range(8)]
    winners = [p.wait(timeout=20) for p in jobs]
    assert winners.count(10) == 1 and winners.count(0) == 7, winners
    winner = str(winners.index(10)).encode()
    assert load(host, IDENT, out) == 1 and out[:1] == winner
    full = b"z" * LIMIT
    assert save(host, IDENT, winner, full) == 1
    assert load(host, IDENT, out) == LIMIT and out.raw == full
    record = directory / ("id-" + IDENT.decode())
    assert record.read_bytes() == full
    for bad in [b"", full + b"z"]:
        record.write_bytes(bad)
        assert load(host, IDENT, out) == ERROR
        assert save(host, IDENT, b"", b"new") == 0
        assert record.read_bytes() == bad


def test_paths(lib, temp):
    read = ffi(lib, "read", 2, c.c_uint64)
    file = temp / "測試 package.dext"
    path = str(file).encode()
    out = c.create_string_buffer(49153)
    assert read(path, out) == 0
    file.write_bytes(b"test")
    assert read(path, out) == 4 and out.value == b"test"
    assert read(path + b"\0other", out) == 0
    assert read(path + b"\xff", out) == 0
    assert read(path, c.create_string_buffer(3)) == 0
    assert read(str(temp).encode(), out) == 0
    hardlink = temp / "hardlink"
    hardlink.hardlink_to(file)
    assert read(str(hardlink).encode(), out) == 0
    hardlink.unlink()
    if WIN:
        assert read(path + b"::$DATA", out) == 0
        assert read(b"\\\\.\\NUL", out) == 0
    link = temp / "link"
    try:
        link.symlink_to(file)
    except OSError as error:
        if not WIN or error.winerror != 1314:
            raise
        print("Skipping symbolic links without Windows developer mode or symlink privilege.")
    else:
        assert read(str(link).encode(), out) == 0
        link.unlink()
        link.symlink_to(temp, target_is_directory=True)
        assert read(str(link / file.name).encode(), out) == 0
        link.unlink()
    file.write_bytes(b"p" * 49152)
    assert read(path, out) == 49152
    file.write_bytes(b"p" * 49153)
    assert read(path, out) == 0


def run(temp):
    libpath = temp / ("test.dll" if WIN else "libtest.dylib")
    args = ["clang", "-Wall", "-Wextra", "-Werror", str(SOURCE), "-o", str(libpath)]
    if WIN:
        args += ["-std=c11", "-shared", "-lbcrypt", "-lshell32", "-lole32", "-luuid"]
        args += ["-Wl,/export:dracula_web_ext_" + f for f in ("read", "verify", "load", "save")]
    else:
        args += ["-std=c23", "-dynamiclib", "-framework", "Security", "-framework", "CoreFoundation"]
    subprocess.run(args, check=True, cwd=temp)
    lib = c.CDLL(str(libpath))
    try:
        verify = ffi(lib, "verify", 3, c.c_uint32)
        assert verify(KEY, SIG, b"Dracula") == 1
        assert verify(KEY, SIG, b"Dracula\0") == 0
        assert verify(KEY, b"3" + SIG[1:], b"Dracula") == 0
        assert verify(KEY, SIG.upper(), b"Dracula") == 0
        assert verify(KEY, SIG[:-1], b"Dracula") == 0
        assert verify(KEY[:-2], SIG, b"Dracula") == 0
        assert verify(b"04" + b"0" * 128, SIG, b"Dracula") == 0
        assert verify(KEY, SIG, b"") == 0
        test_paths(lib, temp)
        host = "org.dracula.native-" + uuid4().hex
        root = Path(os.environ["LOCALAPPDATA"]) if WIN else Path.home() / "Library/Application Support"
        directory = root / "Dracula/Extensions" / ("host-" + host)
        assert not directory.exists()
        try:
            test_record(lib, libpath, directory, host.encode())
        finally:
            if directory.is_dir():
                (directory / ("id-" + IDENT.decode())).unlink(missing_ok=True)
                (directory / ".lock").unlink(missing_ok=True)
                directory.rmdir()
    finally:
        if WIN:
            import _ctypes
            _ctypes.FreeLibrary(lib._handle)


if __name__ == "__main__":
    if len(sys.argv) == 4:
        sys.exit(10 * worker(sys.argv[1], sys.argv[2].encode(), sys.argv[3].encode()))
    if sys.platform not in ("win32", "darwin") or not __debug__:
        sys.exit("Use Python with assertions on Windows or macOS")
    with tempfile.TemporaryDirectory(prefix="dracula extensions ") as tmp:
        run(Path(tmp).resolve())
    print("Native signature, file limits, state isolation and concurrent updates passed.")
