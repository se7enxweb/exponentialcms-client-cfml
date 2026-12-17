#!/usr/bin/env python3
"""A mock of the content API for the HTTP specs (tests/specs/HttpSpec.cfc): python3 tests/mock_server.py [port]

Answers from tests/fixtures on 127.0.0.1 (default port 8765). /api/content/v1/echo answers with the request it got.
"""
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlsplit

FIXTURES = os.path.join(os.path.dirname(os.path.abspath(__file__)), "fixtures")


def fixture(name):
    with open(os.path.join(FIXTURES, name), "rb") as handle:
        return handle.read()


class Handler(BaseHTTPRequestHandler):
    def answer(self, status, body=b"", content_type="application/json", headers=None):
        self.send_response(status)
        if body:
            self.send_header("Content-Type", content_type)
        for name, value in (headers or {}).items():
            self.send_header(name, value)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        if body:
            self.wfile.write(body)

    def do_GET(self):
        parts = urlsplit(self.path)
        path = parts.path
        if path == "/health":
            return self.answer(200, b"{}")
        prefix = "/api/content/v1"
        if not path.startswith(prefix):
            return self.answer(404)
        path = path[len(prefix):]
        if path == "/version":
            return self.answer(200, fixture("version.json"), headers={"X-Exponential-Schema": "89e87004e090"})
        if path == "/content/57":
            if self.headers.get("If-None-Match") == '"c57"':
                return self.answer(304, headers={"ETag": '"c57"'})
            return self.answer(200, fixture("content.json"), headers={"ETag": '"c57"', "X-Exponential-Cache-Tags": "c57 l59"})
        if path == "/content/999":
            return self.answer(404, fixture("not-found.json"), "application/problem+json")
        if path == "/rate":
            body = b'{"type":"about:blank","title":"Too many requests","status":429,"code":"rate_limited"}'
            return self.answer(429, body, "application/problem+json", {"Retry-After": "30"})
        if path == "/broken":
            return self.answer(502, b"<html>Bad gateway</html>", "text/html")
        if path == "/echo":
            length = int(self.headers.get("Content-Length") or 0)
            sent = self.rfile.read(length).decode("utf-8") if length else ""
            body = json.dumps({"method": self.command, "path": parts.path, "query": parts.query, "body": sent,
                               "headers": {k.lower(): v for k, v in self.headers.items()}}).encode()
            return self.answer(200, body)
        if path == "/text":
            return self.answer(200, '{"name":"Grüße"}'.encode(), "application/json; charset=utf-8")
        return self.answer(404, b'{"type":"about:blank","title":"Not found","status":404,"code":"not_found"}',
                           "application/problem+json")

    do_POST = do_GET
    do_PUT = do_GET
    do_PATCH = do_GET
    do_DELETE = do_GET

    def log_message(self, *args):
        pass


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8765
    ThreadingHTTPServer(("127.0.0.1", port), Handler).serve_forever()
