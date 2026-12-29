#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if ! docker compose up -d >/dev/null 2>&1; then bad "docker compose up works" "step 10 (compose.yaml)" "Run it yourself and read the error."; finish; fi
page() { curl -fsS --noproxy '*' -m 5 http://127.0.0.1:8014/ | grep -q 'Welcome to the shop'; }
confirm "The website works" "step 2 or step 10" "Is site/index.html as it was? Look at: docker compose logs web" wait_for 10 page
web=$(docker compose ps -aq web)
get() { docker inspect -f "$1" "$web" 2>/dev/null; }
where="step 10 (compose.yaml)"
same "The web server isn't privileged" "$where" "Remove privileged: true." "false" "$(get '{{.HostConfig.Privileged}}')"
same "It has only the rights it needs" "$where" "Look at cap_drop and cap_add." "drops ALL, adds CHOWN SETGID SETUID" \
  "drops $(d=$(get '{{join .HostConfig.CapDrop " "}}'); echo "${d:-nothing}"), adds $(get '{{join .HostConfig.CapAdd "\n"}}' | sed 's/CAP_//' | sort | tr '\n' ' ' | sed 's/ $//; s/^$/nothing/')"
same "Its files are read-only" "$where" "Add read_only: true." "true" "$(get '{{.HostConfig.ReadonlyRootfs}}')"
confirm "It can't become more powerful" "$where" "Add no-new-privileges:true under security_opt." grep -q no-new-privileges <<<"$(get '{{.HostConfig.SecurityOpt}}')"
same "Only this server can reach it" "$where" "Write 127.0.0.1:8014:80." "127.0.0.1" "$(get '{{range .NetworkSettings.Ports}}{{range .}}{{.HostIp}}{{"\n"}}{{end}}{{end}}' | sort -u | grep . | head -1)"
if docker compose exec -T web true >/dev/null 2>&1; then
  before=$(cat site/index.html)
  confirm "An attacker can't change the page" "$where" "Add :ro at the end of the site mount." not docker compose exec -T web sh -c 'echo x >> /usr/share/nginx/html/index.html'
  [ "$(cat site/index.html)" = "$before" ] || printf '%s\n' "$before" > site/index.html
  wait_for 20 docker compose exec -T db pg_isready -q -h 127.0.0.1 -U postgres
  confirm "An attacker can't reach the database" "$where" "web belongs only on frontend." not docker compose exec -T web nc -z -w2 db 5432
  confirm "The API still reaches the database" "$where" "api belongs on both networks." \
    docker compose exec -T api python -c "import socket; socket.create_connection(('db', 5432), 3)"
else bad "The web server is running" "$where" "Look at: docker compose logs web"; fi
finish
