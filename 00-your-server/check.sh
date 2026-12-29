#!/usr/bin/env bash
NEED_DOCKER=no
source "$(dirname "$0")/../lib/lab.sh"
echo "Checking your server."; echo
again="part 3" new="part 1"
confirm "It has an x86 processor" "$new" "This server has an Arm processor. Choose another size, such as Standard_B2s_v2 (Azure) or t3.large (AWS)." test "$(uname -m)" = x86_64
confirm "It runs Ubuntu" "$new" "The labs were made for Ubuntu 24.04." grep -q '^ID=ubuntu' /etc/os-release
confirm "It has enough memory" "$new" "Choose a size with 8 GB of memory." test "$(awk '/MemTotal/{print int($2/1024)}' /proc/meminfo)" -ge 3500
confirm "It has at least 10 GB of free disk space" "$new" "Make the disk bigger, or remove old images with: docker system prune -a" test "$(df --output=avail -BG / | tail -1 | tr -dc 0-9)" -ge 10
confirm "You can use Docker" "$again" "Run ./setup.sh, then log out and log in again." docker info
major=$(docker version -f '{{.Server.Version}}' 2>/dev/null | cut -d. -f1)
confirm "Docker is new enough" "$again" "Run ./setup.sh. It installs the current version." test "${major:-0}" -ge 28
confirm "Docker Compose is installed" "$again" "Run ./setup.sh again." docker compose version
confirm "Docker can download and run an image" "$again" "Run this and read the error: docker run --rm hello-world" docker run --rm hello-world
confirm "The tools for the labs are installed" "$again" "Run ./setup.sh again." sh -c 'command -v jq && command -v curl && command -v python3 && command -v dockerd-rootless-setuptool.sh && command -v newuidmap'
finish
