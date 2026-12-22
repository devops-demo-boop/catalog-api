#!/bin/sh
# Security team (Ines): are the gate's login attempts kept where nobody in the
# gate can reach them, and does the gate's Logs tab still show them?
# Run from the project folder: sh checks/logcheck.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

CERTS="$(pwd)/certs"
P="$(basename "$(pwd)")"   # stack name = project folder name
RUN="logcheck-$(date +%H%M%S)"   # marks this run's attempts (user agent)
TLS="--cacert /certs/site-ca.crt --resolve portal.site.test:443:10.40.1.10 https://portal.site.test/login"

in_logs() { docker logs "$P"-gate-1 2>&1 | grep -c "$1"; }
kept() {
  if [ "$(docker inspect -f '{{.State.Running}}' "$P"-collector-1 2>/dev/null)" = "true" ]; then
    echo "$(docker exec "$P"-collector-1 grep -c "$1" /evidence/gate.log 2>/dev/null || echo 0)$2"
  else
    echo "none, no collector running"
  fi
}

echo "attacker 10.40.1.66 over TLS, 10 guesses:"
docker run --rm --network "$P"_site --ip 10.40.1.66 -v "$CERTS:/certs:ro" \
  curlimages/curl:8.11.1 sh -c '
  for i in $(seq 1 10); do
    curl -s -o /dev/null -w "%{http_code}\n" -A '"$RUN"' \
      -d "user=anna&password=guess$i" '"$TLS"'
  done' | sort | uniq -c | awk '
    $2 == 401 { p = $1 } $2 == 429 { s = $1 } $2 != 401 && $2 != 429 { f += $1 }
    END { printf "  %d reached the portal, %d slowed down", p, s
          if (f) printf ", %d failed", f
          print "" }'
sleep 1
echo "  attempts in the gate's Logs tab: $(in_logs "$RUN") of 10"
echo "  attempts kept by the collector: $(kept "$RUN" " of 10")"

echo "the gate is recreated, as at every rebuild:"
docker compose up -d --force-recreate --no-deps gate >/dev/null 2>&1
sleep 2
echo "  attempts in the gate's Logs tab: $(in_logs "$RUN") of 10"
echo "  attempts kept by the collector: $(kept "$RUN" " of 10")"

echo "someone inside the gate empties every log file it can write:"
n=$(docker exec "$P"-gate-1 sh -c '
  find / \( -path /proc -o -path /sys -o -path /dev \) -prune -o \
    -type f -name "*.log" -print 2>/dev/null |
  while read f; do : > "$f" && echo "$f"; done' | wc -l)
echo "  log files emptied: $n"
echo "  attempts kept by the collector: $(kept "$RUN" " of 10")"

echo "attempts from 10.40.1.66 kept by the collector, all runs: $(kept '10.40.1.66 - - ')"
