#!/bin/bash
# App tier: very small Python web server on port 8080.
# Shows which server answered, and the database host it is connected to.
mkdir -p /opt/app

cat > /opt/app/server.py <<'PY'
from http.server import BaseHTTPRequestHandler, HTTPServer
import socket

DB_HOST = "${db_host}"
DB_NAME = "${db_name}"

class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/health":
            self.send_response(200)
            self.end_headers()
            self.wfile.write(b"ok")
            return
        body = (
            "<h1>App tier is working</h1>"
            f"<p>Served by app server: {socket.gethostname()}</p>"
            f"<p>Database host: {DB_HOST}</p>"
            f"<p>Database name: {DB_NAME}</p>"
        ).encode()
        self.send_response(200)
        self.send_header("Content-Type", "text/html")
        self.end_headers()
        self.wfile.write(body)

HTTPServer(("0.0.0.0", 8080), Handler).serve_forever()
PY

cat > /etc/systemd/system/app.service <<'UNIT'
[Unit]
Description=Simple app tier
After=network.target

[Service]
ExecStart=/usr/bin/python3 /opt/app/server.py
Restart=always

[Install]
WantedBy=multi-user.target
UNIT

systemctl daemon-reload
systemctl enable app
systemctl start app
