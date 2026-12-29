#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if ! docker build -q -t lab05-app . >/dev/null 2>&1; then
  bad "The image builds" "steps 10 and 11" "Run this and read the error: docker build -t lab05-app ."; finish
fi
lines() { local pattern=$1; shift; "$@" 2>/dev/null | tr -d '\r' | grep -iE "$pattern"; }
settings='^(environment|log level):'
same "Without settings, the app runs as development" "step 10 (Dockerfile)" "Keep the two ENV lines. They are the defaults." \
  "environment: development" "$(lines '^environment:' docker run --rm lab05-app)"
same "In production, the welcome line says production" "steps 10 and 11 (Dockerfile and app.sh)" "Take the RUN line out, and let app.sh print the text." \
  "Welcome to the production site" "$(lines welcome docker run --rm -e APP_ENV=production lab05-app)"
same "Staging uses the settings in staging.env" "step 15 (compose.yaml)" "Look at env_file, and at the spaces at the start of the lines." \
  $'environment: staging\nlog level: info' "$(lines "$settings" docker compose run --rm -T staging)"
same "Production has its own two settings" "step 15 (compose.yaml)" "Look at environment, and at the spaces at the start of the lines." \
  $'environment: production\nlog level: warning' "$(lines "$settings" docker compose run --rm -T production)"
same "All services use the same image" "step 15 (compose.yaml)" "Every service needs the line image: lab05-app" \
  "lab05-app" "$(docker compose config --images 2>/dev/null | sort -u)"
finish
