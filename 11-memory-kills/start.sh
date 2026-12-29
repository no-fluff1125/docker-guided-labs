#!/usr/bin/env bash
# Builds and starts the three services.
# -m is the memory limit. --memory-swap with the same value means: no swap on top of it.
set -euo pipefail
cd "$(dirname "$0")"
for app in prices shop reports; do
  docker build -q -t "lab11-$app" "$app" >/dev/null
  docker rm -f "lab11-$app" >/dev/null 2>&1 || true
done

docker run -d --name lab11-prices --restart=always -m 64m --memory-swap 64m lab11-prices
docker run -d --name lab11-shop --restart=always -m 128m --memory-swap 128m lab11-shop
docker run -d --name lab11-reports --restart=always -m 128m --memory-swap 128m lab11-reports
