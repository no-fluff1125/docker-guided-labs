#!/usr/bin/env bash
# Installs Docker from Docker's own package repository, plus the small tools the labs use.
# Run it once on the server:  ./setup.sh
set -euo pipefail

if [ "$(id -u)" -eq 0 ]; then echo "Run this as your normal user, not root. It uses sudo where needed."; exit 1; fi
. /etc/os-release
if [ "$ID" != ubuntu ]; then echo "These labs were written for Ubuntu. This is $PRETTY_NAME."; exit 1; fi

echo "== 1. Tools used by the labs"
sudo apt-get update -q
sudo apt-get install -y -q ca-certificates curl jq python3 uidmap dbus-user-session

echo "== 2. Docker's package repository"
sudo install -m 0755 -d /etc/apt/keyrings
sudo curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc
sudo chmod a+r /etc/apt/keyrings/docker.asc
sudo tee /etc/apt/sources.list.d/docker.sources >/dev/null <<REPO
Types: deb
URIs: https://download.docker.com/linux/ubuntu
Suites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}
Components: stable
Architectures: $(dpkg --print-architecture)
Signed-By: /etc/apt/keyrings/docker.asc
REPO
sudo apt-get update -q

echo "== 3. Docker"
sudo apt-get install -y -q docker-ce docker-ce-cli containerd.io \
  docker-buildx-plugin docker-compose-plugin docker-ce-rootless-extras

echo "== 4. Let $USER run docker without sudo"
sudo usermod -aG docker "$USER"

echo
echo "Done. Log out and log in again, then run ./check.sh"
