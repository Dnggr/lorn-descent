"""Serves src/ to Roblox Studio as JSON. Localhost only.

Usage: python tools/serve.py   then run tools/sync.luau in Studio.
"""
import json
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path

SRC = Path(__file__).resolve().parent.parent / "src"
HERE = Path(__file__).resolve().parent
TOOLS = {"/bot": HERE / "bot.luau", "/measure": HERE / "measure.luau"}
SUFFIXES = ((".server.luau", "Script"), (".client.luau", "LocalScript"), (".luau", "ModuleScript"))


def collect():
    out = []
    for f in sorted(SRC.rglob("*.luau")):
        for suffix, cls in SUFFIXES:
            if f.name.endswith(suffix):
                path = [*f.relative_to(SRC).parts[:-1], f.name[: -len(suffix)]]
                out.append({"path": path, "class": cls, "source": f.read_text(encoding="utf-8")})
                break
    return out


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path in TOOLS:
            body = json.dumps(TOOLS[self.path].read_text(encoding="utf-8")).encode()
        else:
            body = json.dumps(collect()).encode()
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    print("Serving", SRC, "on http://localhost")
    HTTPServer(("127.0.0.1", 80), Handler).serve_forever()
