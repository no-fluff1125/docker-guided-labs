#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
PASSED=0 FAILED=0 results=()
note() { local t=${2%% *}; results[${t#I}]="  $1  $2"; }
pass() { PASSED=$((PASSED + 1)); note "$G✓ Solved$O" "$1"; }
fail() { FAILED=$((FAILED + 1)); note "$R✕ Open$O  " "$1"; }
if [ ! -f api/venv/lib/packages.bin ] || [ ! -s .lastyear ]; then echo "Run ./setup.sh first."; exit 2; fi
URL=http://127.0.0.1:8088
get() { curl -fsS --noproxy '*' -m 10 "$@" 2>/dev/null; }
api_state() { docker inspect -f "$1" "$(docker compose ps -aq api 2>/dev/null)" 2>/dev/null; }
notes() { get $URL/api/notes | grep -q 'Finish the Docker labs'; }

echo "Building and starting everything from scratch. This takes two or three minutes."
docker compose down -v --remove-orphans >/dev/null 2>&1
if ! docker compose build -q >/dev/null 2>&1; then echo "The API image doesn't build. Run 'docker compose build' and read the error."; exit 1; fi
docker compose up -d >/dev/null 2>&1

for ((i = 0; i < 40; i++)); do
  if notes; then break; fi
  if [ "$(api_state '{{.State.Status}}')" = exited ]; then break; fi
  sleep 1
done

first=$(api_state '{{.State.Status}} {{.RestartCount}}')
if [ "$first" != "running 0" ]; then
  # Give it the second chance the night shift gives it, so the other issues can be tested.
  wait_for 30 docker compose exec -T db pg_isready -q -h 127.0.0.1 -U postgres
  docker compose start api >/dev/null 2>&1
  wait_for 15 notes
fi
up=no; if notes; then up=yes; fi

if [ $up = yes ]; then pass "I1   The notes are on the page"
else fail "I1   The notes aren't on the page: error $(curl -s --noproxy '*' -m 10 -o /dev/null -w '%{http_code}' $URL/api/notes)"; fi
if [ $up = no ]; then fail "I2   Can't be tested before I1 is solved"
elif [ "$first" = "running 0" ]; then pass "I2   The API starts properly the first time"
else fail "I2   The API didn't survive its first start"; fi

job=$(timeout 60 ./migrate.sh 2>&1); code=$?
if [ $code = 0 ] && grep -q 'migration done' <<<"$job"; then pass "I3   The migration job works"; else fail "I3   The migration job failed with exit code $code"; fi

if [ $up = yes ]; then
  environment=$(get $URL/api/info | sed -E 's/.*"environment": ?"([^"]*)".*/\1/')
  if [ "$environment" = production ]; then pass "I4   The page says production"; else fail "I4   The page says $environment"; fi
  if get $URL/api/sample | tar tz 2>/dev/null | grep -q sample-notes.txt; then pass "I5   Customers can download the sample"
  else fail "I5   The sample can't be downloaded: error $(curl -s --noproxy '*' -m 10 -o /dev/null -w '%{http_code}' $URL/api/sample)"; fi
  if get $URL/api/help | grep -q 'notes of the whole team'; then pass "I6   The help page works"
  else fail "I6   The help page doesn't work: error $(curl -s --noproxy '*' -m 10 -o /dev/null -w '%{http_code}' $URL/api/help)"; fi
  real=$(api_state '{{.State.Pid}}'); said=$(timeout 20 ./api-pid.sh 2>/dev/null | tail -1)
  if [ -n "$said" ] && [ "$said" = "$real" ]; then pass "I12  The script prints the API's real number"
  else fail "I12  The script prints ${said:-nothing}, but the API has the number $real"; fi

  uid=$(docker compose exec -T api id -u 2>/dev/null)
  if [ -z "$uid" ] || [ "$uid" = 0 ]; then fail "I16  The API runs as root"
  elif get -X POST $URL/api/export | grep -q exported; then pass "I16  The API runs as user $uid, and the export works"
  else fail "I16  The API runs as user $uid, but the export doesn't work any more"; fi

  before=$(get $URL/api/stats | tr -dc 0-9)
  result=$(python3 - <<'PY'
import http.client
ok = failed = 0
connection = http.client.HTTPConnection("127.0.0.1", 8088, timeout=20)
for i in range(1200):
    try:
        connection.request("GET", f"/api/search?q=labs{i % 7}")
        answer = connection.getresponse()
        answer.read()
        ok, failed = (ok + 1, failed) if answer.status == 200 else (ok, failed + 1)
    except OSError:
        failed += 1
        connection.close()
print(failed)
PY
)
  after=$(get $URL/api/stats | tr -dc 0-9)
  limit=$(api_state '{{.HostConfig.Memory}}')
  if [ "$(api_state '{{.State.OOMKilled}}')" = true ] || [ "$result" != 0 ]; then fail "I8   After 1200 searches: $result failed, OOMKilled=$(api_state '{{.State.OOMKilled}}')"
  elif [ "${limit:-0}" -eq 0 ] || [ "$limit" -gt 209715200 ]; then fail "I8   The API has lost its memory limit of 200 MB"
  elif [ $((${after:-0} - ${before:-0})) -lt 1200 ]; then fail "I8   The statistics don't count every search any more"
  else pass "I8   1200 searches in a row, no failures, and the statistics are right"; fi

  begin=$(date +%s%N); docker compose stop api >/dev/null 2>&1; ms=$((($(date +%s%N) - begin) / 1000000))
  # A clean stop ends with code 0. After ten seconds, Docker gives up and kills it (137).
  if [ $ms -lt 9500 ] && [ "$(api_state '{{.State.ExitCode}}')" = 0 ]; then pass "I7   The API stops in $ms ms"; else fail "I7   The API needed $ms ms to stop, and ended with exit code $(api_state '{{.State.ExitCode}}')"; fi
else
  for t in I4 I5 I6 I7 I8 I12 I16; do fail "$(printf %-4s "$t") Can't be tested before I1 is solved"; done
fi

size=$(docker images --format '{{.Size}}' labfinal-api:latest)
mb=$(awk -v s="$size" 'BEGIN { n = s + 0; if (s ~ /GB/) n *= 1000; if (s ~ /kB/) n /= 1000; printf "%d", n }')
if [ "$mb" -lt 300 ]; then pass "I10  The API image takes up $size"; else fail "I10  The API image takes up $size (the goal is less than 300 MB)"; fi

db=$(docker compose ps -aq db)
ports=$(docker inspect -f '{{range .NetworkSettings.Ports}}{{range .}}{{.HostIp}}:{{.HostPort}} {{end}}{{end}}' "$db" 2>/dev/null)
if [ -z "$ports" ]; then pass "I13  The database isn't open on the server"; else fail "I13  The database is published on $ports"; fi

now=$(docker compose exec -T db sh -c 'if [ -n "$POSTGRES_PASSWORD_FILE" ]; then cat "$POSTGRES_PASSWORD_FILE"; else echo "$POSTGRES_PASSWORD"; fi' 2>/dev/null | tr -d '\r\n')
visible=$(docker image inspect labfinal-api; docker history --no-trunc labfinal-api; docker inspect $(docker compose ps -aq))
if [ "$now" = correct-horse-2024 ]; then fail "I14  The leaked password is still in use"
elif [ -z "$now" ]; then fail "I14  The database has no password"
elif grep -qF -e correct-horse-2024 -e "$now" <<<"$visible" || grep -rqF -e correct-horse-2024 -e "$now" compose.yaml app.env migrate.sh api/Dockerfile api/*.py api/start.sh; then fail "I14  The password is visible in docker inspect, docker history or your project files"
elif [ -n "$(docker save labfinal-api:latest | python3 ../lib/search_image.py "$now" correct-horse-2024)" ]; then fail "I14  The password is in a layer of the image"
else pass "I14  There's a new password, and it isn't visible anywhere"; fi

if ! docker compose exec -T web true >/dev/null 2>&1; then fail "I15  The web server isn't running, so this can't be tested"
elif docker compose exec -T web nc -z -w2 db 5432 >/dev/null 2>&1; then fail "I15  The web server can talk to the database"
else pass "I15  The web server can't talk to the database"; fi

web=$(docker compose ps -aq web)
if ! docker compose exec -T web true >/dev/null 2>&1; then fail "I17  The web server isn't running, so this can't be tested"
else
  open=()
  get $URL/ | grep -q 'Team Notes' || open+=("the page doesn't work")
  for place in /usr/share/nginx/html /etc/nginx/conf.d /usr/bin; do
    if docker compose exec -T -u 0 web sh -c "touch $place/labcheck && rm $place/labcheck" >/dev/null 2>&1; then open+=("it can write to $place"); fi
  done
  caps=$(docker compose exec -T web awk '/CapEff/{print $2}' /proc/1/status | python3 -c 'print(bin(int(input(), 16)).count("1"))')
  if [ "$caps" -gt 4 ]; then open+=("it has $caps rights (capabilities)"); fi
  docker inspect -f '{{.HostConfig.SecurityOpt}}' "$web" | grep -q no-new-privileges || open+=("a program in it could become more powerful")
  if [ ${#open[@]} -eq 0 ]; then pass "I17  The web server is locked down"; else fail "I17  About the web server: $(printf '%s, ' "${open[@]}" | sed 's/, $//')"; fi
fi

job=$(docker compose ps -aq announce)
told=$(docker compose logs announce --no-log-prefix 2>/dev/null | grep -c 'told the team')
state=$(docker inspect -f '{{.State.Status}}, exit code {{.State.ExitCode}}, restarted {{.RestartCount}} times' "$job" 2>/dev/null)
if [ "$state" = "exited, exit code 0, restarted 0 times" ] && [ "$told" = 1 ]; then pass "I9   The team was told exactly once"
else fail "I9   announce: ${state:-not found}. The team was told $told times"; fi

if docker image inspect "$(cat .lastyear)" >/dev/null 2>&1; then fail "I11  The data of last year's version is still on the server"; else pass "I11  Last year's version is gone"; fi

name=labrootless
if ! id $name >/dev/null 2>&1; then fail "I18  There's no user $name yet"
elif id -nG $name | tr ' ' '\n' | grep -qxE 'docker|sudo|admin'; then fail "I18  $name can become administrator"
else
  if ! sudo -n true 2>/dev/null; then echo "  The last test needs sudo, so it may ask for your password."; fi
  if who | grep -q "^$name "; then fail "I18  $name is logged in right now. Log out there, and run the check again"
  elif ! sudo -u $name env -i HOME=/home/$name PATH="$PATH" DOCKER_HOST=unix:///run/user/"$(id -u $name)"/docker.sock docker run --rm alpine:3 true >/dev/null 2>&1; then fail "I18  $name can't run containers when they aren't logged in"
  else pass "I18  $name can run containers, and can't become administrator"; fi
fi

docker compose down -v >/dev/null 2>&1
for n in "${!results[@]}"; do
  case $n in 1) printf '\nGet it working\n' ;; 7) printf '\nKeep it running\n' ;; 13) printf '\nMake it safe\n' ;; esac
  printf '%s\n' "${results[$n]}"
done
echo
if [ "$FAILED" -eq 0 ]; then echo "  All 18 issues are solved. Finish REPORT.md, then compare it with answers/README.md. Well done!"; exit 0; fi
echo "  $PASSED of 18 issues solved."; exit 1
