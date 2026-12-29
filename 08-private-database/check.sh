#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
DBP=(docker compose -f part2/db/compose.yaml)
APP=(docker compose -f part2/app/compose.yaml)
stop_all() { "${APP[@]}" down -v; "${DBP[@]}" down -v; docker compose down -v; } >/dev/null 2>&1
notes() { curl -fsS --noproxy '*' -m 5 http://127.0.0.1:8008/notes 2>/dev/null | grep -q 'learn Docker networks'; }
wait_notes() {  # gives up early if the API has crashed for good
  local i
  for ((i = 0; i < 40; i++)); do
    notes && return 0
    if [ "$(docker inspect -f '{{.State.Status}}' "$("$@" ps -aq api)" 2>/dev/null)" = exited ]; then return 1; fi
    sleep 1
  done
  return 1
}
open_ports() { docker inspect -f '{{range .NetworkSettings.Ports}}{{range .}}{{.HostPort}} {{end}}{{end}}' "$1" 2>/dev/null; }

stop_all
docker compose up -d --build >/dev/null 2>&1
confirm "One project: the notes arrive" "steps 5, 6 and 9 (compose.yaml)" "DB_HOST has to be db, and the API has to wait for service_healthy. Look at: docker compose logs api" wait_notes docker compose
wait_for 30 docker compose exec -T db pg_isready -q -h 127.0.0.1 -U postgres
confirm "One project: web can't reach the database" "steps 7 and 9 (compose.yaml)" "web belongs only on frontend, and db only on backend." \
  sh -c 'docker compose exec -T web true && ! docker compose exec -T web nc -z -w2 db 5432'
same "One project: the database has no open port" "steps 8 and 9 (compose.yaml)" "Remove ports from db." "none" "$(p=$(open_ports "$(docker compose ps -aq db)"); echo "${p:-none}")"
stop_all

"${DBP[@]}" up -d --wait >/dev/null 2>&1; "${APP[@]}" up -d >/dev/null 2>&1
confirm "Two projects: the notes arrive" "steps 13 and 14 (part2)" "Both files need the network called lab08-shared. In the app's file it's external: true." wait_notes "${APP[@]}"
confirm "Two projects: web can't reach the database" "step 14 (part2/app/compose.yaml)" "Only api joins the database network." \
  sh -c 'docker compose -f part2/app/compose.yaml exec -T web true && ! docker compose -f part2/app/compose.yaml exec -T web nc -z -w2 db 5432'
stop_all
finish
