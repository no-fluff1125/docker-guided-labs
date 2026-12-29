#!/usr/bin/env bash
# Stops everything that "labrootless" runs, and deletes that user with its home folder.
set -uo pipefail
name=labrootless
if ! id "$name" >/dev/null 2>&1; then echo "There's no user $name."; exit 0; fi
sudo loginctl disable-linger "$name"
sudo loginctl terminate-user "$name" 2>/dev/null
for _ in $(seq 1 15); do pgrep -u "$name" >/dev/null || break; sleep 1; done
sudo pkill -KILL -u "$name"; sleep 1
sudo userdel --remove "$name" 2>/dev/null
if id "$name" >/dev/null 2>&1; then echo "Couldn't remove $name. Is a session still open?"; exit 1; fi
echo "Removed $name."
