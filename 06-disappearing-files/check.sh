#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
docker build -q -t lab06-dev dev >/dev/null 2>&1
dev() { docker compose -f dev/compose.yaml run --rm -T app "$@" 2>&1; }
same "The app finds its library" "step 12 (dev/compose.yaml)" "Add the line - /app/vendor under volumes." \
  "hello developer, the library works" "$(dev | grep -E 'hello|Error' | tail -1)"
echo "from the server" > dev/app/marker.txt
same "The source code still comes from your server" "step 12 (dev/compose.yaml)" "Keep the line - ./app:/app under volumes." \
  "from the server" "$(dev cat /app/marker.txt | tail -1)"
rm -f dev/app/marker.txt
docker compose -f dev/compose.yaml down -v >/dev/null 2>&1
finish
