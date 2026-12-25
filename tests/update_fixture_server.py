#!/usr/bin/env python3
"""Tiny HTTP fixture server for tests/test_update.gd (serves files and expands __PORT__ in latest.json)."""

import http.server
import pathlib
import socketserver
import sys


def main() -> None:
    root = pathlib.Path(sys.argv[1])
    port_file = pathlib.Path(sys.argv[2])

    class Handler(http.server.SimpleHTTPRequestHandler):
        def __init__(self, *args, **kwargs):
            super().__init__(*args, directory=str(root), **kwargs)

        def do_GET(self):
            request_path = self.path.split("?")[0]
            if request_path.endswith(".json"):
                json_path = root / request_path.lstrip("/")
                if json_path.is_file():
                    text = json_path.read_text(encoding="utf-8")
                    text = text.replace("__PORT__", str(self.server.server_address[1]))
                    data = text.encode("utf-8")
                    self.send_response(200)
                    self.send_header("Content-Type", "application/json; charset=utf-8")
                    self.send_header("Content-Length", str(len(data)))
                    self.end_headers()
                    self.wfile.write(data)
                    return
            super().do_GET()

        def log_message(self, *args):
            pass

    class Server(socketserver.ThreadingTCPServer):
        allow_reuse_address = True

    server = Server(("127.0.0.1", 0), Handler)
    port_file.write_text(str(server.server_address[1]), encoding="utf-8")
    server.serve_forever()


if __name__ == "__main__":
    main()
