"""Serve only build/web at the Pages path, with an iframe preview at /."""
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from io import BytesIO
from pathlib import Path
from urllib.parse import urlsplit

SITE = Path(__file__).resolve().parents[1] / "build" / "web"
PREFIX = "/cybertris/"
PREVIEW = b"""<!doctype html><title>Cybertris iframe preview</title>
<link rel="icon" href="data:,">
<iframe title="Cybertris" src="/cybertris/" allow="autoplay; fullscreen"
        style="width:90vw;aspect-ratio:16/9;border:0"></iframe>"""


class Handler(SimpleHTTPRequestHandler):
    extensions_map = {**SimpleHTTPRequestHandler.extensions_map, ".wasm": "application/wasm",
                      ".js": "text/javascript"}

    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=SITE, **kwargs)

    def send_head(self):
        path = urlsplit(self.path).path
        if path == "/":
            self.send_response(200)
            self.send_header("Content-Type", "text/html")
            self.send_header("Content-Length", str(len(PREVIEW)))
            self.end_headers()
            return BytesIO(PREVIEW)
        if not path.startswith(PREFIX):
            self.send_error(404)
            return None
        self.path = self.path[len(PREFIX) - 1:]
        return super().send_head()


if __name__ == "__main__":
    if not (SITE / "index.html").is_file():
        raise SystemExit("Run tools/build_web.py first.")
    with ThreadingHTTPServer(("127.0.0.1", 8000), Handler) as server:
        print("http://127.0.0.1:8000/cybertris/ (game)   http://127.0.0.1:8000/ (iframe)")
        try:
            server.serve_forever()
        except KeyboardInterrupt:
            pass
