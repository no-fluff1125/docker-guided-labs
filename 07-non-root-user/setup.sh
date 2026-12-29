#!/usr/bin/env bash
# Recreates the old situation: version 1 ran as root and left data behind.
set -euo pipefail
cd "$(dirname "$0")"
docker volume rm lab07-data >/dev/null 2>&1 || true
docker build -q -t lab07-app:1 v1 >/dev/null
for _ in 1 2 3; do docker run --rm -v lab07-data:/data lab07-app:1; done
mkdir -p hostdata
echo "a note you wrote on the server" > hostdata/notes.txt
chmod 755 hostdata; chmod 644 hostdata/notes.txt
echo "Ready. The volume lab07-data has old notes, and the folder hostdata belongs to $(id -un)."
