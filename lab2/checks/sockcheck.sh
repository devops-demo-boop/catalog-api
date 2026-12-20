#!/bin/sh
# Security team: what a shell in the site's watchdog container can do with its
# Docker access, and whether the watchdog can still do its job.
# Run from the project folder.
W=$(docker compose -f ops/compose.yaml ps -q watchdog)
A=$(docker compose ps -q api)
n=0
try() {
  printf '  %-40s ' "$1"
  if docker exec "$W" sh -c "$2" >/dev/null 2>&1; then echo ALLOWED; n=$((n + 1)); else echo blocked; fi
}
echo "From a shell in the watchdog container:"
try "list every container on this host" 'docker ps -q | grep -q .'
try "copy the payment key out of the api" "docker cp $A:/run/secrets/payment_key - | grep -q payment_key"
try "run a command inside the api" "docker exec $A true"
try "start a container with the host's disk" 'docker run --rm -v /:/host docker:27.5.1-cli true'
echo "What the watchdog needs:"
printf '  %-40s ' "restart the api"
if docker exec "$W" sh -c "docker restart -t 2 $A" >/dev/null 2>&1; then echo ALLOWED; else echo blocked; n=$((n + 1)); fi
sleep 3
echo "  back office health:  $(curl -s -m 3 localhost:8085/health)"
if [ "$n" -eq 0 ]; then echo "Result: the watchdog can restart the api and nothing else, OK"
else echo "Result: $n problem(s)"; fi
