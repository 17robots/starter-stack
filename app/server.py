#!/usr/bin/env python3
"""Minimal zero-dependency HTTP service for the starter-stack reference repo."""

import json
import os
from http.server import BaseHTTPRequestHandler, HTTPServer


def build_payload() -> dict:
    return {
        "service": "starter-app",
        "greeting": os.environ.get("GREETING", "hello from 17robots"),
        "env": os.environ.get("APP_ENV", "dev"),
        "secret_configured": bool(os.environ.get("APP_SECRET")),
    }


class Handler(BaseHTTPRequestHandler):
    def _send_json(self, status: int, body: dict) -> None:
        raw = json.dumps(body).encode("utf-8")
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(raw)))
        self.end_headers()
        self.wfile.write(raw)

    def do_GET(self) -> None:
        if self.path == "/healthz":
            self._send_json(200, {"status": "ok"})
            return
        if self.path == "/":
            self._send_json(200, build_payload())
            return
        self._send_json(404, {"error": "not found"})

    def log_message(self, fmt: str, *args) -> None:
        return


def main() -> None:
    host = os.environ.get("HOST", "0.0.0.0")
    port = int(os.environ.get("PORT", "8080"))
    server = HTTPServer((host, port), Handler)
    print(f"starter-app listening on http://{host}:{port}", flush=True)
    server.serve_forever()


if __name__ == "__main__":
    main()
