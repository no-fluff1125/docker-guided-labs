#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
docker build -q -t lab12-wrong-cpu . >/dev/null || exit 1
docker run --rm lab12-wrong-cpu
