#!/usr/bin/env bash
# Runs the app with the folder ./hostdata from this server.
cd "$(dirname "$0")" || exit 1
docker run --rm -v "$PWD/hostdata:/data" lab07-app:2
