#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
name=labrootless
if ! id $name >/dev/null 2>&1; then bad "The user $name exists" "step 4" "Run: ./make-user.sh"; finish; fi
uid=$(id -u $name)
if ! sudo -n true 2>/dev/null; then echo "This check needs sudo, so it may ask for your password."; sudo true || exit 2; fi
rootless() { sudo -u $name env -i HOME=/home/$name PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin DOCKER_HOST=unix:///run/user/"$uid"/docker.sock docker "$@"; }
confirm "$name is an ordinary user" "step 4" "It must not be in the groups sudo or docker." sh -c "! id -nG $name | tr ' ' '\n' | grep -qxE 'sudo|docker|admin'"
confirm "Nobody is logged in as $name" "step 9" "Type exit in the second window. Otherwise this check proves nothing." not sh -c "who | grep -q '^$name '"
if wait_for 5 rootless info; then
  good "Its Docker runs, although nobody is logged in"
  confirm "The website answers" "step 8" "Log in as $name and type: docker start web" wait_for 10 sh -c "curl -fs --noproxy '*' -m 5 http://127.0.0.1:8080 | grep -q nginx"
  confirm "The attack from step 2 doesn't work there" "step 6" "Is it really the rootless Docker?" not rootless run --rm -v /etc:/host-etc:ro alpine:3 cat /host-etc/shadow
else
  bad "Its Docker runs, although nobody is logged in" "steps 6 and 9" "Install it as $name, then turn on lingering."
fi
same "It starts again after a restart of the server" "step 9" "Run: sudo loginctl enable-linger $name" "Linger=yes" "$(loginctl show-user $name -p Linger 2>/dev/null || echo Linger=no)"
finish
