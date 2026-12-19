#!/bin/sh
# Security team: replays the attacker's steps from 2026-12-14 from a shell
# inside the api container, then checks the service. Run from the project folder.
C=$(docker compose ps -q api)
P=$(docker compose port api 8000 | sed 's/.*://')
try() {
  printf '  %-26s ' "$1"
  if docker exec "$C" sh -c "$2" >/dev/null 2>&1; then echo ALLOWED; else echo blocked; fi
}
echo "Attacker steps inside the api container:"
try "run as root"            '[ "$(id -u)" = 0 ]'
try "write a file in /tmp"   'mkdir -p /tmp/.cache/.k && rm -r /tmp/.cache'
try "change /app/start.sh"   ': >> /app/start.sh'
B=$(docker exec "$C" awk '/CapBnd/ {print $2}' /proc/self/status)
echo "  capabilities left:         $(docker exec "$C" capsh --decode="$B" | sed 's/.*=//; s/^$/none/')"
echo "Service:"
echo "  health:          $(curl -s "localhost:$P/health")"
echo "  network check:   $(curl -s -o /dev/null -w '%{http_code}' "localhost:$P/diag/ping?host=redis")"
echo "  orders in Redis: $(docker compose exec -T redis redis-cli llen orders:latest)"
