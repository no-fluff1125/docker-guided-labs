#!/usr/bin/env bash
# Starts a small download server that only this server itself can reach.
set -euo pipefail
cd "$(dirname "$0")"
docker rm -f lab03-web >/dev/null 2>&1 || true
docker run -d --name lab03-web -p 127.0.0.1:8003:80 -v "$PWD/download:/usr/share/nginx/html:ro" nginx:alpine >/dev/null
for _ in $(seq 1 20); do curl -fs --noproxy '*' http://127.0.0.1:8003/tool.tar.gz.sha256 >/dev/null 2>&1 && break; sleep 0.5; done
echo "Ready. The download server runs at http://127.0.0.1:8003"
