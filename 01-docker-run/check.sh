#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
confirm "The hello-world image is on your server" "step 3" "Run: docker run hello-world" docker image inspect hello-world
same "Your container lab01-sleeper is running" "step 6" "Start it again. If the name is taken, run: docker rm -f lab01-sleeper" \
  "true" "$(docker inspect -f '{{.State.Running}}' lab01-sleeper 2>/dev/null)"
finish
