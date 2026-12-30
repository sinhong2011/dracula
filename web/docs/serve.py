"""Serve the checked-in site at the GitHub Pages subpath."""
from functools import partial
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path


class Pages(SimpleHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/":
            self.send_response(302)
            self.send_header("Location", "/dracula/")
            self.end_headers()
            return
        super().do_GET()

    def translate_path(self, path):
        return super().translate_path(path.removeprefix("/dracula/"))


if __name__ == "__main__":
    docs = Path(__file__).resolve().parents[2] / "docs"
    handler = partial(Pages, directory=docs)
    with ThreadingHTTPServer(("127.0.0.1", 8080), handler) as server:
        print("http://127.0.0.1:8080/dracula/guide/")
        server.serve_forever()
