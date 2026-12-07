"""デモ用の小さな Web アプリ。どの Pod が応答したか分かるようにホスト名を返す。"""

import json
import os
import socket
from http.server import BaseHTTPRequestHandler, HTTPServer

VERSION = os.environ.get("APP_VERSION", "dev")


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/healthz":
            body = b"ok"
            ctype = "text/plain"
        else:
            body = json.dumps({
                "message": "Hello from EKS! (v2)",
                "version": VERSION,
                "pod": socket.gethostname(),
            }, ensure_ascii=False).encode()
            ctype = "application/json"
        self.send_response(200)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        if self.path != "/healthz":  # ヘルスチェックのログは出さない
            super().log_message(fmt, *args)


if __name__ == "__main__":
    HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
