#!/usr/bin/env bash
source "$(dirname "$0")/../lib/lab.sh"
docker image inspect lab12-app >/dev/null 2>&1 || docker build -q -t lab12-app app >/dev/null 2>&1
last() { ( cd "$1" && timeout 60 ./run.sh 2>&1 ) | grep -vE '^$|docker run --help' | tail -1 | sed -E 's/.*(exec: ")/\1/' | cut -c1-150; }
story() {  # story NUMBER FOLDER TITLE "should be" TIP
  same "Story $1: $3" "step $(($1 + 1)) ($2)" "$5" "$4" "$(last "$2")"
}
story 1 1-env-file "the quotation marks" "app is up: orders, using postgres://db.internal/orders" "Remove the quotation marks in prod.env."
story 2 2-start-script "the script that may not run" "app is up: orders, using postgres://db/orders" "Run: chmod +x 2-start-script/start.sh"
story 3 3-line-endings "the Windows line endings" "app is up: orders, using postgres://db/orders" "Run the sed command from step 4."
story 4 4-wrong-cpu "the wrong processor" "app is up: compiled for this processor" "Remove --platform=linux/arm64 from the Dockerfile."
story 5 5-config-file "the file nobody may read" "app is up: orders in production, using postgres://db/orders" "Run: chmod 644 5-config-file/config.json"
if curl -fs --noproxy '*' http://127.0.0.1:5012/v2/ >/dev/null 2>&1; then
  docker pull -q localhost:5012/lab12-shop:1 >/dev/null 2>&1 && docker tag localhost:5012/lab12-shop:1 localhost:5012/lab12-shop:latest
  story 6 6-old-image "the old image" "app is up: version 2" "Add --pull always to run.sh."
else bad "Story 6: the old image" "step 7" "Run ./6-old-image/publish.sh first."; fi
finish
