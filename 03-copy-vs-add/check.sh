#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if ! curl -fsS --noproxy '*' -m 3 http://127.0.0.1:8003/tool.tar.gz -o /dev/null 2>/dev/null; then
  bad "The practice download server is running" "step 2" "Run: ./setup.sh"; finish
fi
if ! docker build -q -t lab03-app . >/dev/null 2>&1; then
  bad "The image builds" "step 9 (Dockerfile)" "Run this and read the error: docker build -t lab03-app ."; finish
fi
good "The image builds"
same "The program works" "step 9 (Dockerfile)" "COPY keeps the backup packed. The tool needs --unpack=true." \
  $'backup found\nrestore tool 1.4: the backup is valid' "$(docker run --rm lab03-app 2>&1)"
confirm "The Dockerfile checks the download" "step 9 (Dockerfile)" "Add --checksum=sha256:... to the ADD line." grep -Eq -- '--checksum=sha256:[0-9a-f]{64}' Dockerfile
confirm "Ordinary files use COPY" "step 9 (Dockerfile)" "Write COPY app.sh . instead of ADD app.sh ." grep -Eiq '^[[:space:]]*COPY[[:space:]].*app\.sh' Dockerfile
finish
