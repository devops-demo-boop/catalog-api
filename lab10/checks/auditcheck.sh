#!/bin/sh
# Security team (Ines): does every guess the portal answers show which account
# it was for, and is any password written down anywhere?
# Run from the project folder: sh checks/auditcheck.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

CERTS="$(pwd)/certs"
P="$(basename "$(pwd)")"   # stack name = project folder name
G="$P"-gate-1
C="$P"-collector-1
RUN="auditcheck-$(date +%H%M%S)"   # marks this run's attempts (user agent)
TLS="--cacert /certs/site-ca.crt --resolve portal.site.test:443:10.40.1.10 https://portal.site.test/login"

# $1 = attacker address, $2 = account, $3 = 1 to send the guesses as the
# second machine's tool sends them (its requests, copied as they arrived)
replay() {
  docker run --rm --network "$P"_site --ip "$1" -v "$CERTS:/certs:ro" \
    curlimages/curl:8.11.1 sh -c '
    for i in 1 2 3 4 5; do
      if [ "'"$3"'" = 1 ]; then
        printf "lang=" > /tmp/form
        head -c 60000 /dev/zero | tr "\0" "e" >> /tmp/form
        printf "&user='"$2"'&password=guess$i" >> /tmp/form
      else
        printf "user='"$2"'&password=guess$i" > /tmp/form
      fi
      curl -s -o /dev/null -w "%{http_code}\n" -A '"$RUN"' \
        --data-binary @/tmp/form '"$TLS"'
    done' | awk '
      $1 == 401 || $1 == 200 { p++ } $1 != 401 && $1 != 200 { r++; c[$1]++ }
      END { printf "  reached the portal: %d, refused at the gate: %d", p, r
            for (k in c) printf " (%s)", k
            print "" }'
}

# $1 = where (logs or kept), $2 = attacker address, $3 = account
count() {
  if [ "$1" = logs ]; then docker logs "$G" 2>&1; else
    docker exec "$C" cat /evidence/gate.log 2>/dev/null; fi |
  grep "$RUN" | grep "^.*$2 - " | awk -v a="user=$3" '
    { n++ } / (401|200) [0-9]+ / { p++; if (index($0, a)) s++ }
    END { printf "%d of 5 lines, account shown: %d of %d that reached the portal", n, s, p }'
}

for m in "10.40.1.67 anna 0" "10.40.1.68 joy 1"; do
  set -- $m
  if [ "$3" = 1 ]; then echo "second machine $1 over TLS, 5 guesses with its tool:"
  else echo "attacker $1 over TLS, 5 guesses:"; fi
  replay "$1" "$2" "$3"
  sleep 1
  echo "  gate's Logs tab: $(count logs "$1" "$2")"
  echo "  collector: $(count kept "$1" "$2")"
done

code=$(docker run --rm --network "$P"_site --ip 10.40.1.20 -v "$CERTS:/certs:ro" \
  curlimages/curl:8.11.1 -s -o /dev/null -w "%{http_code}" --max-time 5 -A "$RUN" \
  -d "user=minh&password=Copper-Meadow-41" $TLS)
case $code in
  200) echo "a staff member logs in over TLS: login ok" ;;
  000) echo "a staff member logs in over TLS: no answer" ;;
  *)   echo "a staff member logs in over TLS: login refused ($code)" ;;
esac
sleep 1

PW="-e guess[0-9] -e Copper-Meadow-41"
found() { if [ "${1:-0}" -gt 0 ] 2>/dev/null; then echo "YES, $1"; else echo "none"; fi; }
echo "passwords written down, this run's guesses or the staff password:"
echo "  in the gate's Logs tab: $(found "$(docker logs "$G" 2>&1 | grep "$RUN" | grep -c $PW)")"
echo "  kept by the collector: $(found "$(docker exec "$C" grep "$RUN" /evidence/gate.log 2>/dev/null | grep -c $PW)")"
n=$(docker exec "$G" sh -c '
  for d in $(awk "\$4 ~ /^rw/ && \$2 !~ /^\/(proc|sys|dev)/ && \$2 !~ /^\/etc\/(hosts|hostname|resolv.conf)$/ { print \$2 }" /proc/mounts); do
    grep -rl -e "guess[0-9]" -e Copper-Meadow-41 "$d" 2>/dev/null
  done' 2>/dev/null | sort -u | wc -l)
echo "  in files inside the gate: $(found "$n")"
