#!/bin/sh
# Security team (Ines): replays last night's password guessing and one staff
# login through the site load balancer, like they arrive at the site.
# Run from the project folder: sh checks/logincheck.sh

guess() {
  # $1 = address of the machine, $2 = extra curl option for a forged header
  docker run --rm --network lab3_site --ip "$1" curlimages/curl:8.11.1 sh -c '
    for i in $(seq 1 30); do
      curl -s -o /dev/null -w "%{http_code}\n" '"$2"' \
        -d "user=anna&password=guess$i" http://10.40.1.10/login
    done' | sort | uniq -c | awk '
      $2 == 401 { p = $1 } $2 == 429 { s = $1 } $2 != 401 && $2 != 429 { f += $1 }
      END { printf "%d reached the portal, %d slowed down", p, s
            if (f) printf ", %d failed", f
            print "" }'
}

echo "attacker 10.40.1.66, 30 guesses:"
echo "  $(guess 10.40.1.66 '')"
echo "attacker 10.40.1.66, 30 guesses with a forged address header:"
echo "  $(guess 10.40.1.66 '-H "X-Forwarded-For: 203.0.113.$i"')"
code=$(docker run --rm --network lab3_site --ip 10.40.1.20 curlimages/curl:8.11.1 \
  -s -o /dev/null -w "%{http_code}" -d "user=minh&password=Copper-Meadow-41" http://10.40.1.10/login)
case $code in
  200) echo "staff 10.40.1.20 (shift lead), right after: login ok" ;;
  *)   echo "staff 10.40.1.20 (shift lead), right after: login refused ($code)" ;;
esac
