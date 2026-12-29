#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if ! docker volume inspect lab07-data >/dev/null 2>&1 || [ ! -d hostdata ]; then
  bad "The practice data exists" "step 2" "Run: ./setup.sh"; finish
fi
if ! docker build -q -t lab07-app:2 . >/dev/null 2>&1; then
  bad "The image builds" "step 6 (Dockerfile)" "Run this and read the error: docker build -t lab07-app:2 ."; finish
fi
last() { "$@" 2>&1 | tail -1 | sed -E 's/, [0-9]+ notes/, notes/'; }
closed() { case $1 in *[2367]) return 1 ;; esac; }

docker volume rm lab07-check >/dev/null 2>&1
same "A new volume works, and the app isn't root" "step 6 (Dockerfile)" "Create /data and give it to app, before the USER line." \
  "running as user 10001, notes saved" "$(last docker run --rm -v lab07-check:/data lab07-app:2)"
docker volume rm lab07-check >/dev/null 2>&1
same "The old volume works" "step 7" "Change the owner of the old files with the chown command." \
  "running as user 10001, notes saved" "$(last docker run --rm -v lab07-data:/data lab07-app:2)"
old=$(docker run --rm -v lab07-data:/data alpine:3 grep -c 'written by user 0' /data/notes.txt 2>/dev/null)
confirm "The old notes are still there" "step 2 and step 7" "Run ./setup.sh to get them back, then repair the volume." test "${old:-0}" -ge 3
same "The folder on your server works, with your own user ID" "step 8 (run-host.sh)" "Add --user \"\$(id -u):\$(id -g)\" to docker run." \
  "running as user $(id -u), notes saved" "$(last ./run-host.sh)"
confirm "Nothing is open to everyone" "step 9" "Don't use chmod 777. Use: chmod 755 hostdata" \
  closed "$(stat -c %a hostdata)"
finish
