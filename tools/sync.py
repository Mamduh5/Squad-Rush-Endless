"""Read-only, loopback-only source server for Roblox Studio (development only).

GET /bundle        every script in src/ plus src/place.json (?qa=1 adds qa/place)
GET /file/<path>   one .luau file from tools/ or qa/
Start: python tools/sync.py   (exits at once if it is already running)
Fixed address http://localhost - Studio's allowlist accepts host names only, so
the default port 80 is used. Nothing in src/ refers to this server.
"""
import json
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
READABLE = [ROOT / "tools", ROOT / "qa"]


def bundle(qa):
    files = []
    for base in [ROOT / "src"] + ([ROOT / "qa" / "place"] if qa else []):
        for path in sorted(base.rglob("*.luau")):
            parts = list(path.relative_to(base).parts)
            name, kind = parts[-1][:-5], "ModuleScript"
            if name.endswith(".server"):
                kind, name = "Script", name[:-7]
            elif name.endswith(".client"):
                kind, name = "LocalScript", name[:-7]
            files.append({"path": parts[:-1], "name": name, "class": kind, "source": path.read_text(encoding="utf-8")})
    settings = json.loads((ROOT / "src" / "place.json").read_text(encoding="utf-8"))
    return {"files": files, "settings": settings}


class Handler(BaseHTTPRequestHandler):  # GET only; every other method returns 501
    def do_GET(self):
        path, _, query = self.path.partition("?")
        code, body = 404, b"not found"
        if path == "/ping":
            code, body = 200, b"squad-rush-sync"
        elif path == "/bundle":
            code, body = 200, json.dumps(bundle("qa=1" in query)).encode()
        elif path.startswith("/file/"):
            target = (ROOT / path[6:]).resolve()
            if target.suffix == ".luau" and target.is_file() and any(target.is_relative_to(r) for r in READABLE):
                code, body = 200, target.read_bytes()
        self.send_response(code)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


def running():
    try:
        return urllib.request.urlopen("http://127.0.0.1/ping", timeout=1).read() == b"squad-rush-sync"
    except OSError:
        return False


if __name__ == "__main__":
    if running():
        print("already running")
    else:
        ThreadingHTTPServer(("127.0.0.1", 80), Handler).serve_forever()
