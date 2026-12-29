#!/usr/bin/env bash
cd "$(dirname "$0")" || exit 1
# Prepares story 5 once. Git can't store this permission, so a copy from GitHub doesn't have it.
if [ ! -e .prepared ]; then chmod 600 ../5-config-file/config.json; touch .prepared; fi
docker run --rm -e DATABASE_URL=postgres://db/orders lab12-app
