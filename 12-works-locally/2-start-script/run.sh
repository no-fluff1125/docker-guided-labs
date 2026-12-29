#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
docker build -q -t lab12-start-script . >/dev/null || exit 1
docker run --rm -e DATABASE_URL=postgres://db/orders lab12-start-script
