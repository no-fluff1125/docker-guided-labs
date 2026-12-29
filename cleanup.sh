#!/usr/bin/env bash
# Removes the containers, volumes, networks and images that a lab created, and nothing else.
#   ./cleanup.sh 07       one lab
#   ./cleanup.sh final    the final project
#   ./cleanup.sh all      everything the labs created
set -u

clean() {
  local p="lab$1" images
  images=$(docker images --format '{{.Repository}}:{{.Tag}}' | grep -E "^([a-z0-9.]+:[0-9]+/)?${p}-")
  {
    docker ps -aq --filter "name=^${p}[-_]"
    for i in $images; do docker ps -aq --filter "ancestor=$i"; done
  } | sort -u | xargs -r docker rm -f -v >/dev/null
  docker volume ls -q --filter "name=^${p}[-_]" | xargs -r docker volume rm >/dev/null
  docker network ls -q --filter "name=^${p}[-_]" | xargs -r docker network rm >/dev/null
  if [ -n "$images" ]; then xargs docker rmi -f >/dev/null <<<"$images"; fi
  echo "Cleaned up: $p"
}

case "${1:-}" in
  [0-9][0-9] | final) clean "$1" ;;
  [0-9]) clean "0$1" ;;
  all) for n in 01 02 03 04 05 06 07 08 09 10 11 12 13 14 15 final; do clean "$n"; done ;;
  *) echo "Usage: ./cleanup.sh 07 | final | all"; exit 1 ;;
esac
