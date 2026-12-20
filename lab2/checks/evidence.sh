#!/bin/sh
# Security team: keeps what INCIDENT.md rule 1 asks for before a container is
# removed: a snapshot image and the logs. Run from the project folder:
#   sh checks/evidence.sh <container name>
c=$1
s=$(docker inspect -f '{{index .Config.Labels "com.docker.compose.service"}}' "$c" 2>/dev/null) || { echo "no container named $c"; exit 1; }
[ -n "$s" ] || s=$c
d=$(date +%F)
docker commit "$c" "evidence/$s:$d" >/dev/null && echo "snapshot image: evidence/$s:$d"
docker logs "$c" > "evidence/$s-logs.txt" 2>&1
echo "logs: evidence/$s-logs.txt, $(wc -l < "evidence/$s-logs.txt" | tr -d ' ') lines"
