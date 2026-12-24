#!/bin/sh
# Security team: reach check of the court booking stack.
# For each path it opens a connection from inside one container to another,
# and for each published port it reads where Docker publishes it on this computer.
# Each row prints what it got, what the hall wants, and PASS or FAIL.
# Run from the project folder: sh checks/reach.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

P="$(basename "$(pwd)")"   # stack name = project folder name
PROBE=curlimages/curl:8.11.1
ALL=0; OK=0

row() {   # row WHAT GOT WANT
  ALL=$((ALL + 1))
  if [ "$2" = "$3" ]; then OK=$((OK + 1)); r=PASS; else r=FAIL; fi
  printf '%-22s %-8s %-8s %s\n' "$1" "$2" "$3" "$r"
}

# path FROM TO PORT WANT: from inside the FROM container, open a connection to TO:PORT,
# on every address TO has on any network (a name that does not resolve proves nothing).
# WANT is open or closed.
path() {
  s=$(docker inspect -f '{{.State.Status}}' "$P-$1-1" 2>/dev/null)
  ips=$(docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}} {{end}}' "$P-$2-1" 2>/dev/null)
  if [ "$s" != running ]; then got="${s:-missing}"
  elif docker run --rm --network "container:$P-$1-1" --entrypoint sh "$PROBE" -c \
       'for ip in $0; do nc -z -w 1 "$ip" "$1" && exit 0; done; exit 1' "$ips" "$3" >/dev/null 2>&1
  then got=open; else got=closed; fi
  row "$1 > $2:$3" "$got" "$4"
}

# published SERVICE PORT WANT: where Docker publishes the container port on this computer.
# WANT is site (every address of this computer, so the hall's network too),
# local (this computer only) or none (not published).
published() {
  b=$(docker port "$P-$1-1" "$2/tcp" 2>/dev/null | head -n 1)
  case "$b" in
    "") got=none ;;
    127.0.0.1:*) got=local ;;
    *) got=site ;;
  esac
  row "hall > $1:$2" "$got" "$3"
}

echo "path                   got      want"
# Paths from finding 2 of the pentest note:
path web api 8000 open
path web db 5432 closed

# The residents' page, asked through the web front as a resident's browser would.
n=$(docker run --rm --network "container:$P-web-1" "$PROBE" -s -m 5 http://127.0.0.1/api/slots 2>/dev/null \
  | grep -o '"free": [0-9]*' | grep -o '[0-9]*$')
echo "residents' page through the web front: ${n:-no} free slots"
echo "paths as wanted: $OK of $ALL"
