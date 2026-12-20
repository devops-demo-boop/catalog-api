#!/bin/sh
# Security team: who can reach what around the demo stack. Run from the project folder.
A=$(docker compose ps -q api)
R=$(docker compose ps -q redis)
PRJ=$(docker inspect -f '{{index .Config.Labels "com.docker.compose.project"}}' "$A")
yes_no() { if "$@" >/dev/null 2>&1; then echo ALLOWED; else echo blocked; fi; }
other() {
  for n in $(docker network ls -q --filter label=com.docker.compose.project="$PRJ"); do
    [ "$(docker network inspect -f '{{.Internal}}' "$n")" = true ] && continue
    docker run --rm --network "$n" redis:7.4.1-alpine nc -z -w 2 redis 6379 && return 0
  done
  for c in $(docker compose ps -q); do
    [ "$c" = "$A" ] || [ "$c" = "$R" ] && continue
    docker run --rm --network container:"$c" redis:7.4.1-alpine nc -z -w 2 redis 6379 && return 0
  done
  return 1
}
echo "Who can reach what:"
echo "  api -> internet:          $(yes_no docker exec "$A" python -c "import socket; socket.create_connection(('1.1.1.1', 443), 3)")"
echo "  redis -> internet:        $(yes_no docker exec "$R" nc -z -w 3 1.1.1.1 443)"
echo "  other container -> redis: $(yes_no other)"
echo "Service:"
echo "  back office -> port 8085: $(curl -s -m 3 -o /dev/null -w '%{http_code}' localhost:8085/health)"
echo "  network check:            $(curl -s -m 5 -o /dev/null -w '%{http_code}' 'localhost:8085/diag/ping?host=redis')"
echo "  orders in Redis:          $(docker compose exec -T redis redis-cli llen orders:latest)"
