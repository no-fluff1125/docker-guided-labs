#!/usr/bin/env bash
# Starts the four patients, each with a different problem.
set -euo pipefail
cd "$(dirname "$0")"
for app in orders reports cleanup mailer; do
  docker build -q -t "lab09-$app" "images/$app" >/dev/null
  docker rm -f "lab09-$app" >/dev/null 2>&1 || true
done

docker run -d --name lab09-orders --restart=always lab09-orders
docker run -d --name lab09-reports --restart=always -m 100m --memory-swap 100m lab09-reports
docker run -d --name lab09-cleanup --restart=always lab09-cleanup
docker run -d --name lab09-mailer --restart=always lab09-mailer sh -c "/app/start.sh"
