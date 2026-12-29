#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if [ ! -f app/venv/lib/packages.bin ]; then bad "The practice clutter is there" "step 2" "Run: ./setup.sh"; finish; fi
echo "Building the image. This can take a minute or two."; echo
if ! docker build -q -t lab10-app app >/dev/null 2>&1; then
  bad "The image builds" "step 10 (app/Dockerfile)" "Run this and read the first error: docker build -t lab10-app app"; finish
fi
good "The image builds"
size=$(docker images --format '{{.Size}}' lab10-app:latest)
mb=$(awk -v s="$size" 'BEGIN { n = s + 0; if (s ~ /GB/) n *= 1000; if (s ~ /kB/) n /= 1000; printf "%d", n }')
if [ "$mb" -lt 300 ]; then good "It's smaller than 300 MB ($size)"; else bad "It's smaller than 300 MB" "steps 7 to 10" "Use python:3.11-slim in both stages, and a .dockerignore file." "less than 300MB" "$size"; fi
docker rm -f lab10-check >/dev/null 2>&1
docker run -d --name lab10-check -p 127.0.0.1:18010:8000 lab10-app >/dev/null 2>&1
answers() { curl -fsS --noproxy '*' -m 3 http://127.0.0.1:18010/ | grep -q '"status":"ok"'; }
confirm "The app answers" "steps 8 and 10 (app/Dockerfile)" "The second stage needs the package libpq5. Look at: docker run --rm lab10-app" wait_for 15 answers
same "It doesn't run as root" "step 10 (app/Dockerfile)" "Add the useradd and USER lines to the second stage." "user 10001" "user $(docker exec lab10-check id -u 2>/dev/null)"
docker rm -f lab10-check >/dev/null 2>&1
inside() { docker run --rm --entrypoint sh lab10-app -c "$1" 2>/dev/null; }
confirm "There's no compiler in it" "step 7 (app/Dockerfile)" "Install gcc only in the first stage." not inside 'command -v gcc'
same "There's no clutter in it" "step 9 (app/.dockerignore)" "List .git, venv and tests in app/.dockerignore." "none" \
  "$(c=$(inside 'cd /app && ls -d .git venv tests' | tr '\n' ' '); echo "${c:-none}")"
finish
