#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
get() { docker inspect -f "$2" "$1" 2>/dev/null; }
LIMIT=(-m 128m --memory-swap 128m)
for app in prices shop reports; do docker build -q -t "lab11-$app" "$app" >/dev/null 2>&1; done
same "prices runs without being killed" "step 5 (start.sh), then ./start.sh" "It needs about 90 MB. Set both limits to 150m." \
  "running, killed for memory: false" "$(get lab11-prices '{{.State.Status}}, killed for memory: {{.State.OOMKilled}}')"
confirm "prices still has a limit" "step 5 (start.sh)" "Keep -m and --memory-swap." test "$(get lab11-prices '{{.HostConfig.Memory}}')" -gt 0
result=$(docker run --rm "${LIMIT[@]}" lab11-shop python load_test.py 2>&1)
confirm "shop survives 4000 visitors with 128 MB" "step 7 (shop/app.py)" "Use lru_cache with a maxsize." grep -q 'survived=yes' <<<"$result"
cached=$(sed -n 's/.*from_cache=\([0-9]*\).*/\1/p' <<<"$result")
confirm "shop still keeps popular pages" "step 7 (shop/app.py)" "Don't remove the cache. Give it a maximum size." test "${cached:-0}" -ge 1500
same "The report finishes with 128 MB" "step 8 (reports/report.py)" "Read one row at a time instead of using readlines()." \
  "rows=3000000 total=148500000" "$(r=$(docker run --rm "${LIMIT[@]}" lab11-reports python report.py 2>&1 | tail -1); echo "${r:-(killed for memory, no output)}")"
finish
