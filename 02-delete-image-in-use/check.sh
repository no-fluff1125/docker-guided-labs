#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
get() { docker inspect -f "$2" "$1" 2>/dev/null; }
same "The container lab02-web is running" "step 3" "Start it again: docker start lab02-web" "true" "$(get lab02-web '{{.State.Running}}')"
confirm "The name lab02-app:1 is back" "step 9" "Give the image its name with docker tag." docker image inspect lab02-app:1
used=$(get lab02-web '{{.Image}}')
confirm "The name points to the image that your container uses" "step 9" "Tag the image ID you saved in step 6." \
  test -n "$used" -a "$used" = "$(docker image inspect -f '{{.Id}}' lab02-app:1 2>/dev/null)"
finish
