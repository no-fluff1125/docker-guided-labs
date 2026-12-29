#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
docker run --rm -e DATABASE_URL=postgres://db/orders -v "$PWD/config.json:/etc/app/config.json:ro" lab12-app
