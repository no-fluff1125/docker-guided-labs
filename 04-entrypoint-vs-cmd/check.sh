#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if ! docker build -q -t lab04-app . >/dev/null 2>&1; then
  bad "The image builds" "step 7 (Dockerfile)" "Run this and read the error: docker build -t lab04-app ."; finish
fi
name=lab04-check
port() {  # starts the app and prints its "listening" line
  docker rm -f $name >/dev/null 2>&1; docker run -d --name $name lab04-app "$@" >/dev/null 2>&1
  wait_for 10 sh -c "docker logs $name 2>&1 | grep -q listening"; docker logs $name 2>&1 | grep listening
}
same "Without options, it uses port 8000" "step 7 (Dockerfile)" "The ENTRYPOINT line needs square brackets and quotes." "listening on port 8000" "$(port)"
same "With --port 9000, it uses port 9000" "step 8 (start.sh)" 'The last line has to end with "$@".' "listening on port 9000" "$(port --port 9000)"
docker stop $name >/dev/null 2>&1
code=$(docker inspect -f '{{.State.ExitCode}}' $name 2>/dev/null)
if [ "$code" = 0 ]; then good "It stops quickly and cleanly"
else bad "It stops quickly and cleanly" "step 8 (start.sh)" "The last line has to start with exec." "exit code 0" "exit code $code (137 means that Docker had to end it by force)"; fi
confirm "The start script still runs first" "step 8 (start.sh)" 'Keep the line: echo "preparing..."' sh -c "docker logs $name 2>&1 | grep -q preparing"
docker rm -f $name >/dev/null 2>&1
finish
