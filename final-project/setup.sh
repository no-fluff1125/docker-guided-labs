#!/usr/bin/env bash
# Prepares the project the way you found it: with clutter, and with last year's version still on the server.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p api/venv/lib api/.git/objects
head -c 40000000 /dev/urandom > api/venv/lib/packages.bin
head -c 20000000 /dev/urandom > api/.git/objects/pack.bin
docker rm -f labfinal-lastyear >/dev/null 2>&1 || true
docker build -q -t labfinal-old:1 - >/dev/null <<'DOCKERFILE'
FROM alpine:3
RUN head -c 30000000 /dev/urandom > /lastyear.bin
DOCKERFILE
docker image inspect -f '{{.Id}}' labfinal-old:1 > .lastyear
docker run -d --name labfinal-lastyear --init labfinal-old:1 sleep infinity >/dev/null
echo "Ready. Now run: docker compose up -d --build"
