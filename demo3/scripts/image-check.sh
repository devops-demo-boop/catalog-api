#!/bin/sh
# Team CI gate for the API image. Run it from the repo root after every build:
#   sh scripts/image-check.sh
# Rules: the image is at most 500 MB, and no .env file is inside the image.
# Every run appends one line to build-checks.txt, the team's build log.
IMAGE=demo3-api
MAX_MB=500
docker image inspect "$IMAGE" > /dev/null || exit 1
bytes=$(docker history --human=false --format '{{.Size}}' "$IMAGE" | awk '{ s += $1 } END { printf "%d", s }')
mb=$((bytes / 1000000))
src=$(docker history --human=false --format '{{.Size}} {{.CreatedBy}}' "$IMAGE" \
  | grep 'COPY \. \.' | head -1 \
  | awk '{ if ($1 >= 1000000) printf "%.1f MB", $1 / 1000000; else printf "%.1f kB", $1 / 1000 }')
if docker run --rm --entrypoint test "$IMAGE" -e /app/.env; then env=yes; else env=no; fi
result=PASS
[ "$mb" -gt "$MAX_MB" ] && result=FAIL
[ "$env" = yes ] && result=FAIL
echo "image size: $mb MB (limit $MAX_MB MB)"
echo "source layer (COPY . .): ${src:-?}"
echo ".env inside the image: $env"
echo "result: $result"
echo "$(date '+%Y-%m-%d %H:%M') | $result | image $mb MB of $MAX_MB | source layer ${src:-?} | .env in image: $env" >> build-checks.txt
