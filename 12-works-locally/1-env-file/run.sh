#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
docker run --rm --env-file prod.env lab12-app
