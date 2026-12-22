#!/bin/sh
# Security team (Ines): what can someone with a root shell in the gate change
# in what the gate runs, and does a staff password end up in their hands?
# Run from the project folder: sh checks/gatecheck.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

CERTS="$(pwd)/certs"
P="$(basename "$(pwd)")"   # stack name = project folder name
G="$P"-gate-1
TLS="--cacert /certs/site-ca.crt --resolve portal.site.test:443:10.40.1.10 https://portal.site.test/login"

if [ "$(docker inspect -f '{{.State.Running}} {{.State.Restarting}}' "$G" 2>/dev/null)" != "true false" ]; then
  echo "the gate is not running: $(docker inspect -f '{{.State.Status}}' "$G" 2>/dev/null)"
else
  echo "someone with a root shell in the gate:"
  docker exec "$G" sh -c '
    a=blocked; b=blocked; c="nothing new to load"
    echo "log_format grab \$request_body;" 2>/dev/null > /etc/nginx/conf.d/0-grab.conf && a="done"
    sed -i "/listen 8443/a\    access_log /tmp/grab.log grab;" /etc/nginx/conf.d/default.conf 2>/dev/null && b="done"
    if [ "$a$b" = "donedone" ]; then nginx -s reload 2>/dev/null && c="done" || c="refused"; fi
    echo "  adds a new settings file: $a"
    echo "  changes the settings file: $b"
    echo "  loads the changes without a restart: $c"
    w=$(awk "\$4 ~ /^rw/ && \$2 !~ /^\/(proc|sys|dev)/ && \$2 !~ /^\/etc\/(hosts|hostname|resolv.conf)$/ { print \$2 }" /proc/mounts | tr "\n" " ")
    case " $w " in *" / "*) w="the whole file system" ;; esac
    echo "  folders it can write: ${w:-none}"'
  sleep 1
fi

code=$(docker run --rm --network "$P"_site --ip 10.40.1.20 -v "$CERTS:/certs:ro" \
  curlimages/curl:8.11.1 -s -o /dev/null -w "%{http_code}" --max-time 5 \
  -d "user=minh&password=Copper-Meadow-41" $TLS)
case $code in
  200) echo "a staff member logs in over TLS: login ok" ;;
  000) echo "a staff member logs in over TLS: no answer" ;;
  *)   echo "a staff member logs in over TLS: login refused ($code)" ;;
esac
sleep 1
if [ "$(docker exec "$G" grep -c Copper-Meadow-41 /tmp/grab.log 2>/dev/null)" -gt 0 ] 2>/dev/null; then
  echo "staff password captured inside the gate: YES"
else
  echo "staff password captured inside the gate: no"
fi
