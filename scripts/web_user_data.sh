#!/bin/bash
# Web tier: Nginx. Home page is served here, /api/ goes to the internal ALB (app tier).
dnf install -y nginx

cat > /usr/share/nginx/html/index.html <<'HTML'
<h1>3-Tier AWS Project</h1>
<p>Web tier is working.</p>
<p><a href="/api/">Click here to call the App tier</a></p>
HTML

# Full nginx config (replaces the default one)
cat > /etc/nginx/nginx.conf <<'CONF'
user nginx;
worker_processes auto;
pid /run/nginx.pid;

events {
    worker_connections 1024;
}

http {
    include       /etc/nginx/mime.types;
    default_type  application/octet-stream;
    access_log    /var/log/nginx/access.log;

    server {
        listen 80 default_server;
        server_name _;
        root /usr/share/nginx/html;

        location /health {
            access_log off;
            return 200 "ok";
        }

        location /api/ {
            proxy_pass http://${internal_alb_dns}/;
            proxy_set_header Host $host;
            proxy_set_header X-Real-IP $remote_addr;
        }
    }
}
CONF

systemctl enable nginx
systemctl restart nginx
