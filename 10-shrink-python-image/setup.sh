#!/usr/bin/env bash
# Adds the clutter that real projects have.
set -euo pipefail
cd "$(dirname "$0")"
mkdir -p app/venv/lib app/.git/objects
head -c 40000000 /dev/urandom > app/venv/lib/packages.bin
head -c 20000000 /dev/urandom > app/.git/objects/pack.bin
echo "Ready. The app folder is now $(du -sh app | cut -f1)."
