#!/usr/bin/env bash
# Plays the part of the release pipeline. Version 1 was deployed last week, so this server still has it.
# Yesterday version 2 was pushed to the registry with the same tag, "latest".
set -euo pipefail
image=localhost:5012/lab12-shop
docker rm -f lab12-registry >/dev/null 2>&1 || true
docker run -d --name lab12-registry -p 127.0.0.1:5012:5000 registry:2 >/dev/null
until curl -fs --noproxy '*' http://127.0.0.1:5012/v2/ >/dev/null 2>&1; do sleep 0.5; done
for v in 1 2; do
  printf 'FROM alpine:3\nCMD ["echo", "app is up: version %s"]\n' $v | docker build -q -t $image:$v - >/dev/null
  docker push -q $image:$v >/dev/null
done
docker tag $image:2 $image:latest && docker push -q $image:latest >/dev/null
docker tag $image:1 $image:latest
docker rmi $image:2 >/dev/null
echo "The registry has version 2 as 'latest'."
