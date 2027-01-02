"""Run an isolated Blood loopback client against HTTP and WebSocket fixtures."""
import base64
import hashlib
import os
import shutil
import subprocess
import tempfile
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
ABORTED = threading.Event()
DISCONNECTED = threading.Event()


class Fixture(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def do_POST(self):
        assert self.path == "/post?query=ok"
        assert self.headers["X-Test"] == "probe"
        assert self.rfile.read(4) == b"demo"
        self.send_response(201)
        self.send_header("Connection", "close")
        self.send_header("Content-Length", "5")
        self.end_headers()
        self.wfile.write(b"reply")

    def do_GET(self):
        self.connection.settimeout(12)
        if self.path == "/slow":
            self.close_connection = True
            self.send_response(200)
            self.send_header("Content-Type", "application/octet-stream")
            self.send_header("Content-Length", "1024")
            self.end_headers()
            self.wfile.write(b"x" * 700)
            try:
                if not self.rfile.read(1):
                    ABORTED.set()
            except ConnectionError:
                ABORTED.set()
            return
        if self.path == "/verify":
            self.send_response(204 if ABORTED.wait(3) and DISCONNECTED.wait(3) else 409)
            self.send_header("Connection", "close")
            self.end_headers()
            return
        assert self.path == "/echo"
        key = self.headers["Sec-WebSocket-Key"] + "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"
        self.send_response(101)
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", base64.b64encode(hashlib.sha1(key.encode()).digest()).decode())
        self.end_headers()
        for kind in (1, 2):
            op, length = self.rfile.read(2)
            assert op == 0x80 | kind and 128 <= length < 254
            mask = self.rfile.read(4)
            body = bytes(v ^ mask[i % 4] for i, v in enumerate(self.rfile.read(length - 128)))
            # Fragment each message in two to test native reassembly.
            self.wfile.write(bytes([kind, 1]) + body[:1] + bytes([128,len(body)-1]) + body[1:])
        try:
            if self.rfile.read(1) in (b"", b"\x88"):
                DISCONNECTED.set()
        except ConnectionError:
            DISCONNECTED.set()
        self.close_connection = True


def run():
    compiler = os.environ.get("BLOOD_EXE", "blood")
    with ThreadingHTTPServer(("127.0.0.1", 0), Fixture) as server, tempfile.TemporaryDirectory() as d:
        folder = Path(d)
        shutil.copytree(ROOT / "pkg/dracula_net", folder / "pkg/dracula_net")
        (folder / "workspace.blood").write_text('Workspace { members: ["pkg/*"], toolchain: "0.0.30" }\n')
        app = folder / "pkg/net_probe"
        app.mkdir()
        (app / "package.blood").write_text('''Package {
    name: "net_probe"
    version: "0.1.0"
    entry: "net_probe.main"
    caps: [.Clock]
    deps: [Dep { name: "dracula.net", allow_ffi: true }]
}
''')
        source = Path(__file__).with_name("net_probe.blood").read_text(encoding="utf-8")
        (app / "main.blood").write_text(source.replace(":PORT", ":"+str(server.server_port)), encoding="utf-8")
        threading.Thread(target=server.serve_forever, daemon=True).start()
        try:
            subprocess.run([compiler, "run", "net_probe.main"], cwd=d, timeout=100, check=True)
            assert ABORTED.wait(3) and DISCONNECTED.wait(3), "cancel did not close both transports"
        finally:
            server.shutdown()
    print("Passed HTTP POST, status and bytes, fragmented WebSocket text and binary, and cancellation.")


if __name__ == "__main__":
    run()
