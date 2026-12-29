#!/usr/bin/env bash
# Scans an image for known security holes.   ./scan.sh IMAGE [other trivy options]
# Trivy only gets a copy of the image as a file. It doesn't get access to Docker.
set -euo pipefail
TRIVY=aquasec/trivy:0.69.3@sha256:bcc376de8d77cfe086a917230e818dc9f8528e3c852f7b1aff648949b6258d1c

image=${1:?Usage: ./scan.sh IMAGE}; shift
case ${image##*/} in *:* | *@*) ;; *) image=$image:latest ;; esac   # without a tag, docker save would export every tag
if [ $# -eq 0 ]; then set -- --severity HIGH,CRITICAL; fi
folder=$(mktemp -d)
trap 'rm -f "$folder/image.tar"; rmdir "$folder"' EXIT

docker image inspect "$image" >/dev/null 2>&1 || docker pull -q "$image" >/dev/null
docker save "$image" -o "$folder/image.tar"
docker run --rm -v lab14-trivy:/root/.cache/trivy -v "$folder:/scan:ro" "$TRIVY" \
  image --quiet --scanners vuln --input /scan/image.tar "$@"
