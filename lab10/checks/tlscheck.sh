#!/bin/sh
# Security team (Ines): the night's replay and staff logins over TLS, with a
# capture on the load balancer's networks.
# Run from the project folder: sh checks/tlscheck.sh

CERTS="$(pwd)/certs"
P="$(basename "$(pwd)")"   # stack name = project folder name
TLS="--cacert /certs/site-ca.crt --resolve portal.site.test:443:10.40.1.10 https://portal.site.test/login"

guess() {
  # $1 = extra curl option for a forged header
  docker run --rm --network "$P"_site --ip 10.40.1.66 -v "$CERTS:/certs:ro" \
    curlimages/curl:8.11.1 sh -c '
    for i in $(seq 1 30); do
      curl -s -o /dev/null -w "%{http_code}\n" '"$1"' \
        -d "user=anna&password=guess$i" '"$TLS"'
    done' | sort | uniq -c | awk '
      $2 == 401 { p = $1 } $2 == 429 { s = $1 } $2 != 401 && $2 != 429 { f += $1 }
      END { printf "%d reached the portal, %d slowed down", p, s
            if (f) printf ", %d failed", f
            print "" }'
}

staff() {
  # $1 = curl target options
  docker run --rm --network "$P"_site --ip 10.40.1.20 -v "$CERTS:/certs:ro" \
    curlimages/curl:8.11.1 -s -o /dev/null -w "%{http_code}" --max-time 5 \
    -d "user=minh&password=Copper-Meadow-41" $1
}

say() {
  case $1 in
    200) echo "login ok" ;;
    000) echo "no answer" ;;
    *)   echo "login refused ($1)" ;;
  esac
}

echo "attacker 10.40.1.66 over TLS, 30 guesses:"
echo "  $(guess '')"
echo "attacker 10.40.1.66 over TLS, 30 guesses with a forged address header:"
echo "  $(guess '-H "X-Forwarded-For: 203.0.113.$i"')"

docker run -d --rm --name "$P"-capture --network container:"$P"-lb-1 \
  nicolaka/netshoot:v0.13 timeout 15 tcpdump -i any -l -A -n tcp >/dev/null
sleep 3
echo "staff 10.40.1.20 over TLS, right after: $(say "$(staff "$TLS")")"
echo "staff 10.40.1.20 over plain HTTP: $(say "$(staff http://10.40.1.10/login)")"
sleep 1
seen=$(docker logs "$P"-capture 2>/dev/null | grep -c "Copper-Meadow-41")
docker rm -f "$P"-capture >/dev/null 2>&1
if [ "$seen" -gt 0 ]; then
  echo "staff password in clear text on the load balancer's networks: YES"
else
  echo "staff password in clear text on the load balancer's networks: no"
fi
