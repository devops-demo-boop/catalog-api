#!/bin/sh
# Security team (Ines): our runbook, used since the first incident. Keeps the
# evidence of a container before it is recreated, in a new folder under
# forensics/. With no container, checks every folder in forensics/ against
# its checksums.
# Run from the project folder: sh checks/collect.sh <container>

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

# Where the files come from:
#   changed  every path docker diff reports as added or changed, copied out
#            with docker cp
#   mounts   every folder mounted writable inside the container, read from
#            inside it with tar
FILES=changed

# Tools:
# sums FILE...       the checksum line of each file
sums() { if command -v sha256sum >/dev/null; then sha256sum "$@"; else shasum -a 256 "$@"; fi; }
# sums_of DIR        the checksum line of every file under DIR, but SHA256SUMS
sums_of() { (cd "$1" && find . -type f ! -name SHA256SUMS | sort | while read f; do sums "$f"; done); }
# seal DIR           a short checksum of DIR/SHA256SUMS: one value that pins
#                    every file listed in it
seal() { sums "$1/SHA256SUMS" | cut -c1-16; }
# field X.Y          one field of docker inspect for the container, e.g. field Id
field() { docker inspect -f "{{.$1}}" "$C" 2>/dev/null; }
# is STATE           whether the container is in that state, e.g. is Running
is() { [ "$(field State.$1)" = true ]; }
# quit TEXT          prints the text and stops
quit() { echo "$*"; exit; }
# count FILE         how many lines FILE of this copy has
count() { echo $(($(wc -l < "$D/$1"))); }
# note LABEL: CMD    runs the command and adds the line "LABEL: <what it printed>"
#                    to the manifest of this copy, e.g. note image: field Image
# say LABEL: CMD     prints that line in the report, e.g. say log: count log.txt
labelled() {
  l=; while [ $# -gt 0 ]; do l="$l $1"; shift; case "$l" in *:) break; esac; done
  echo "${l# } $("$@")"
}
# incident LABEL: CMD  adds the line "- LABEL: <what it printed>" to the list
#                    of sealed copies at the end of INCIDENT.md
note() { labelled "$@" >> "$D/manifest.txt"; }
say() { echo "  $(labelled "$@")"; }
incident() { echo "- $(labelled "$@")" >> INCIDENT.md; }

C="$1"
if [ -z "$C" ]; then
  for d in forensics/*/; do
    [ -f "$d/SHA256SUMS" ] || continue
    n=$(wc -l < "$d/SHA256SUMS"); ok=$(cd "$d" && sums -c SHA256SUMS 2>/dev/null | grep -c ': OK$')
    echo "${d%/}: $((ok)) of $((n)) files match their checksums, seal $(seal "$d")"
  done
  exit
fi
if ! is Running; then
  quit $C is not running
fi

T=$(date +%H%M%S); D="forensics/$C-$T"; mkdir -p "$D/files"
echo "evidence of $C in $D:"
note container: field Id
note image: field Image
note made at: date -u
note made by user: id -u
note on machine: uname -sm
note files read: echo $FILES

docker commit "$C" "forensics/$C:$T" >/dev/null
echo "  snapshot image: forensics/$C:$T"
docker top "$C" -o pid,user,args > "$D/processes.txt"
echo "  processes: $(($(wc -l < "$D/processes.txt") - 1)) kept in processes.txt"
docker logs "$C" > "$D/log.txt" 2>&1
echo "  log: $(($(wc -l < "$D/log.txt"))) lines kept in log.txt"

if [ "$FILES" = mounts ]; then
  docker exec "$C" sh -c '
    tar cf - $(awk "\$4 ~ /^rw/ && \$2 !~ /^\/(proc|sys|dev)/ && \$2 !~ /^\/etc\/(hosts|hostname|resolv.conf)$/ { print \$2 }" /proc/mounts) 2>/dev/null' |
    tar xf - -C "$D/files" 2>/dev/null
  from="from the writable mounts, read inside the container with tar"
else
  docker diff "$C" > "$D/changed.txt"
  for f in $(awk '$1 != "D" { print $2 }' "$D/changed.txt"); do
    if [ -z "$(docker diff "$C" | awk -v p="$f/" '$1 != "D" && index($2, p) == 1')" ]; then
      mkdir -p "$D/files$(dirname "$f")"
      docker cp "$C:$f" "$D/files$(dirname "$f")/" 2>/dev/null
    fi
  done
  from="listed by docker diff, copied out with docker cp"
fi
echo "  files: $(($(find "$D/files" -type f | wc -l))) copied, $from"
echo "  manifest: $(($(cat "$D/manifest.txt" 2>/dev/null | wc -l))) lines in manifest.txt"
