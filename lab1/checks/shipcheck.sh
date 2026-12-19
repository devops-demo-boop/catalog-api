#!/bin/sh
# Security team: looks for the refunds SDK licence everywhere the API image travels,
# then checks that the site can pull the candidate. Run from the project folder.
REG=localhost:5055
IMG=$REG/orders-api:candidate
LIC=$(sed -n 's/^SDK_LICENSE=//p' .env)
SHORT=$(echo "$LIC" | cut -c1-9)...
n=0
hit() { n=$((n + 1)); echo "  LICENCE $1"; }
bad() { n=$((n + 1)); echo "  PROBLEM: $1"; }
echo "Ship check for $IMG (licence $SHORT)"

echo "1. Running API container:"
A=$(docker compose ps -q api)
if [ -z "$A" ]; then bad "the api container is not running"
elif docker inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$A" | grep -q "$LIC"; then hit "in its settings (Env)"
else echo "  clean"; fi

echo "2. API image:"
c=$n
docker image inspect -f '{{range .Config.Env}}{{println .}}{{end}}' "$IMG" | grep -q "$LIC" && hit "in the image settings (Env)"
for s in $(docker history --no-trunc --format '{{.CreatedBy}}' "$IMG" | grep "$LIC" | sed "s/$LIC/$SHORT/" | cut -c1-60 | tr ' ' '~'); do
  hit "in the build step: $(echo "$s" | tr '~' ' ')"
done
[ "$n" -eq "$c" ] && echo "  clean"
v=$(docker run --rm --entrypoint cat "$IMG" /opt/refunds/refunds_sdk/VERSION 2>/dev/null)
echo "  refunds SDK unlocked in the image: ${v:-NO}"

echo "3. Build records on this machine:"
c=$n
for id in $(docker buildx history ls --format '{{.Ref}}' 2>/dev/null | sed 's#.*/##'); do
  info=$(docker buildx history inspect "$id" 2>/dev/null)
  echo "$info" | grep -q "$LIC" && hit "in the build record $(echo "$info" | sed -n 's/^Name:[[:space:]]*//p'), started $(echo "$info" | sed -n 's/^Started:[[:space:]]*//p')"
done
[ "$n" -eq "$c" ] && echo "  clean"

echo "4. Staging registry (what the site can pull):"
c=$n
R=$(docker compose ps -q registry)
if [ -z "$R" ]; then bad "the registry container is not running"; else
  f=$(docker exec "$R" sh -c "grep -rl '$LIC' /var/lib/registry | wc -l" | tr -d ' ')
  m=$(docker exec "$R" sh -c 'ls /var/lib/registry/docker/registry/v2/repositories/orders-api/_manifests/revisions/sha256 | wc -l' | tr -d ' ')
  echo "  manifests stored for orders-api: $m"
  [ "$f" -gt 0 ] && hit "in $f stored file(s)"
  [ "$n" -eq "$c" ] && echo "  clean"
  ACC='application/vnd.oci.image.index.v1+json,application/vnd.docker.distribution.manifest.list.v2+json,application/vnd.oci.image.manifest.v1+json,application/vnd.docker.distribution.manifest.v2+json'
  get() { curl -sf -H "Accept: $ACC" "http://$REG/v2/orders-api/$1"; }
  ok=0; all=0
  for d in $(get manifests/candidate | grep -o 'sha256:[0-9a-f]\{64\}'); do
    sub=$(get "manifests/$d")
    if [ -n "$sub" ]; then parts=$(echo "$sub" | grep -o 'sha256:[0-9a-f]\{64\}'); else parts=$d; fi
    for p in $parts; do
      all=$((all + 1))
      curl -sfI -H "Accept: $ACC" "http://$REG/v2/orders-api/blobs/$p" >/dev/null && ok=$((ok + 1))
    done
  done
  echo "  pull test of the candidate tag: $ok of $all parts download"
  [ "$all" -gt 0 ] && [ "$ok" -eq "$all" ] || bad "the candidate tag does not pull"
fi

if [ "$n" -eq 0 ] && [ -n "$v" ]; then echo "Result: licence found nowhere, the candidate pulls, OK to ship"
else echo "Result: $n problem(s), do not ship"; fi
