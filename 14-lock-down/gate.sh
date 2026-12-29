#!/usr/bin/env bash
# Runs before every release. It stops the release (exit code 1) if the image has serious security holes.
cd "$(dirname "$0")" || exit 2
./scan.sh "${1:?Usage: ./gate.sh IMAGE}" --severity HIGH,CRITICAL --exit-code 1
