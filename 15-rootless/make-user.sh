#!/usr/bin/env bash
# Creates the user "labrootless": no sudo, not in the docker group, and you can log in with your own SSH key.
set -euo pipefail
name=labrootless
if ! id "$name" >/dev/null 2>&1; then sudo useradd --create-home --shell /bin/bash "$name"; fi
if [ -s "$HOME/.ssh/authorized_keys" ]; then
  sudo install -d -m 700 -o "$name" -g "$name" "/home/$name/.ssh"
  sudo install -m 600 -o "$name" -g "$name" "$HOME/.ssh/authorized_keys" "/home/$name/.ssh/authorized_keys"
else
  echo "You have no ~/.ssh/authorized_keys here, so set a password instead: sudo passwd $name"
fi
echo "Created $name ($(id "$name"))"
echo "Its block of user numbers for containers: $(grep "^$name:" /etc/subuid)"
