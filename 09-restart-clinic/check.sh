#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
get() { docker inspect -f "$2" "$1" 2>/dev/null; }
if ! docker image inspect lab09-orders >/dev/null 2>&1; then bad "The patients exist" "step 1" "Run: ./start.sh"; finish; fi
state='{{.State.Status}}, restarted {{.RestartCount}} times'
sleep 2
same "orders runs without restarting" "step 2" "It needs the setting PAYMENT_API_URL." "running, restarted 0 times" "$(get lab09-orders "$state")"
same "reports runs without restarting" "step 3" "Start it with -m 300m --memory-swap 300m." "running, restarted 0 times" "$(get lab09-reports "$state")"
confirm "reports still has a memory limit" "step 3" "Raise the limit, but keep one." test "$(get lab09-reports '{{.HostConfig.Memory}}')" -gt 0
same "cleanup ran once and stopped" "step 4" "Start it with --restart=on-failure." "exited, restarted 0 times" "$(get lab09-cleanup "$state")"
same "mailer runs without restarting" "step 5" "The file is called /app/run.sh." "running, restarted 0 times" "$(get lab09-mailer "$state")"
finish
