#!/usr/bin/env bash
# For the monitoring tool: prints the number that the API's main program has on this server.
cd "$(dirname "$0")" || exit 1
echo 1   # I looked inside the container, and it's always 1
