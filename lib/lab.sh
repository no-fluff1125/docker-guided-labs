# shellcheck shell=bash
# Shared helpers for the check scripts. You don't need to read or change this file.

cd "$(dirname "${BASH_SOURCE[1]}")" || exit 2
if [ -t 1 ]; then G=$'\e[32m' R=$'\e[31m' B=$'\e[1m' O=$'\e[0m'; else G='' R='' B='' O=''; fi
right=0 wrong=0 problems=''

good() { right=$((right + 1)); printf '%s✓ Right%s  %s\n' "$G" "$O" "$1"; }

# bad "what should be true" "where to fix it" "tip" ["should be" "yours"]
bad() {
  wrong=$((wrong + 1))
  problems+=$'\n'"${R}✕ Wrong${O}  ${B}$1${O}"$'\n'
  if [ $# -gt 3 ]; then
    problems+="         Should be:    ${4//$'\n'/$'\n'                       }"$'\n'
    problems+="         Yours:        ${R}${5//$'\n'/$'\n'                       }${O}"$'\n'
  fi
  problems+="         Go back to:   $2"$'\n'"         Tip:          $3"$'\n'
}

# confirm "what should be true" "where to fix it" "tip" command...    right if the command succeeds
confirm() {
  local what=$1 where=$2 tip=$3; shift 3
  if "$@" >/dev/null 2>&1; then good "$what"; else bad "$what" "$where" "$tip"; fi
}

# same "what should be true" "where to fix it" "tip" "should be" "yours"
same() { if [ "$4" = "$5" ]; then good "$1"; else bad "$1" "$2" "$3" "$4" "${5:-(nothing)}"; fi; }

# wait_for SECONDS command...   succeeds as soon as the command does
wait_for() {
  local tries=$1 i; shift
  for ((i = 0; i < tries; i++)); do "$@" >/dev/null 2>&1 && return 0; sleep 1; done
  return 1
}

not() { ! "$@"; }

finish() {
  printf '%s\n' "$problems"
  if [ "$wrong" -eq 0 ]; then printf '%sAll %s are right. Well done!%s\n' "$B" "$right" "$O"; exit 0; fi
  printf '%s%s right, %s to fix.%s Go back to the steps above, then run ./check.sh again.\n' "$B" "$right" "$wrong" "$O"
  exit 1
}

if [ "${NEED_DOCKER:-yes}" = yes ]; then
  if ! docker info >/dev/null 2>&1; then
    echo "Can't reach Docker. Is it running, and did you log out and in again after Lab 0?"; exit 2
  fi
  echo "Checking your work. This takes a moment."; echo
fi
