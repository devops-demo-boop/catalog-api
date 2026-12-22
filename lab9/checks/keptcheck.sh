#!/bin/sh
# Security team (Ines): where does the collector keep the record, would the
# platform's weekly redeploy remove it, and is every earlier line still in it?
# Run from the project folder: sh checks/keptcheck.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

P="$(basename "$(pwd)")"   # stack name = project folder name
C="$P"-collector-1
TOOL=curlimages/curl:8.11.1

# $1 = volume name: "<lines> lines, first kept <time>" of /evidence/gate.log
record() {
  docker run --rm -v "$1":/v:ro --entrypoint sh $TOOL -c '
    if [ -s /v/gate.log ]; then
      echo "$(wc -l < /v/gate.log) lines, first kept $(head -1 /v/gate.log | cut -c1-19)"
    else echo "0 lines"; fi'
}

v=$(docker inspect -f '{{range .Mounts}}{{if eq .Destination "/evidence"}}{{.Name}}{{end}}{{end}}' "$C" 2>/dev/null)
if [ -z "$v" ]; then
  echo "the collector is not running"
else
  echo "the collector keeps every line in the volume: $v"
  if docker compose config --format json 2>/dev/null | tr -d ' \n' | grep -q '"evidence":{[^}]*"external":true'; then
    echo "  removed by the platform's redeploy: no (external)"
  else
    echo "  removed by the platform's redeploy: YES (compose removes it with down -v)"
  fi
  echo "  $(record "$v")"
fi

echo "evidence volumes on the Docker host:"
for x in $(docker volume ls -q | grep -E "^(${P}_)?evidence\$"); do
  if [ "$x" = "$v" ]; then u="the collector writes here"; else u="not used"; fi
  echo "  $x: $(record "$x"), $u"
done

n=$(find . -name "*.log" -type f 2>/dev/null | wc -l)
echo "log files in the project folder: $n"
