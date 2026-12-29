#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
if [ ! -s secrets/db_password.txt ]; then bad "The new secrets exist" "step 1" "Run: ./setup.sh"; finish; fi
ALL=("$(cat secrets/db_password.txt)" "$(cat secrets/api_token.txt)" pw-old-summer2024 tok-old-4711)
leaks() { local t; for t in "${ALL[@]}"; do grep -qF -- "$t" <<<"$1" && return 0; done; return 1; }
if ! docker build -q --secret id=api_token,src=secrets/api_token.txt -t lab13-app app >/dev/null 2>&1; then
  bad "The image builds" "step 6 (app/Dockerfile)" "Run the build command from step 6 and read the error."; finish
fi
confirm "The price list was downloaded" "step 6 (app/Dockerfile)" "Keep the line that runs fetch_prices.py." docker run --rm --entrypoint test lab13-app -s prices.json
inimage="$(docker history --no-trunc --format '{{.CreatedBy}}' lab13-app; docker image inspect lab13-app; docker save lab13-app | python3 ../lib/search_image.py "${ALL[@]}")"
confirm "There's no secret in the image" "step 6 (app/Dockerfile)" "Use --mount=type=secret for the token, and delete the ENV line with the password." not leaks "$inimage"
docker compose down -v >/dev/null 2>&1; docker compose up -d >/dev/null 2>&1
wait_for 30 sh -c "docker compose logs app 2>/dev/null | grep -qE 'connected|Error'"
same "The app connects, and isn't root" "steps 7 and 8" "Look at: docker compose logs app. Did you run chmod 644 secrets/db_password.txt?" \
  "connected to the database, running as user 10001" "$(docker compose logs app --no-log-prefix 2>/dev/null | grep -E 'connected|Error' | tail -1)"
ids=$(docker compose ps -aq 2>/dev/null)
# shellcheck disable=SC2086
confirm "There's no secret in docker inspect" "step 7 (compose.yaml)" "Use the settings that end in _FILE." not leaks "$(docker inspect $ids 2>/dev/null)"
confirm "There's no secret in your files" "steps 6 and 7" "Look again in compose.yaml and app/Dockerfile." not leaks "$(cat compose.yaml app/Dockerfile)"
same "Only you can open the secrets folder" "step 5" "Run: chmod 700 secrets" "mode 700" "mode $(stat -c %a secrets)"
finish
