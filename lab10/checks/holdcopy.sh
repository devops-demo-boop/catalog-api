#!/bin/sh
# Legal hold (security team, Ines): before every redeploy, a dated copy of the
# kept record with its checksum, in a hold folder outside the project folder.
# Run from the project folder: sh checks/holdcopy.sh

# Number every output line, so each line can be pointed at by its number.
if [ -z "$NUMBERED" ]; then NUMBERED=1 sh "$0" "$@" | awk '{ printf "%2d| %s\n", NR, $0; fflush() }'; exit; fi

P="$(basename "$(pwd)")"   # stack name = project folder name
HOLD="$HOME/evidence-hold/$P"
TOOL=curlimages/curl:8.11.1

# docker run -v would quietly create an empty volume of that name: stop first.
if ! docker volume inspect "$P"_evidence >/dev/null 2>&1; then
  echo "no volume ${P}_evidence, nothing to copy"; exit
fi

# Tools:
# kept           prints the kept record
kept() { docker run --rm -v "$P"_evidence:/v:ro --entrypoint cat $TOOL /v/gate.log 2>/dev/null; }
# last_copy      true if the hold folder has a copy; then LAST is the newest
#                copy and N its number of lines
last_copy() {
  LAST=$(ls "$HOLD"/gate-*.log 2>/dev/null | tail -1)
  [ -n "$LAST" ] && N=$(($(wc -l < "$LAST")))
}
# starts_with F  true if the kept record starts with every line of file F
starts_with() { kept | head -n "$(($(wc -l < "$1")))" | cmp -s - "$1"; }
# intact         checks every copy on hold against SHA256SUMS; then ALL is
#                the number of copies listed and OK the number that match;
#                true if they all match
intact() {
  ALL=$(($(wc -l < "$HOLD/SHA256SUMS")))
  OK=$(cd "$HOLD" && shasum -a 256 -c SHA256SUMS 2>/dev/null | grep -c ': OK$')
  [ "$OK" = "$ALL" ]
}

mkdir -p "$HOLD"
if ! last_copy; then
  echo no copy on hold yet so nothing to compare
elif starts_with $LAST; then
  echo the record still starts with all $N lines of the last copy
else
  echo LINES MISSING: the record no longer starts with the $N lines of the last copy
fi
if ! kept | grep -q .; then
  echo the record is empty so no copy is taken
  exit
fi

T=$(date +%Y%m%d-%H%M%S)
kept > "$HOLD/gate-$T.log"
(cd "$HOLD" && shasum -a 256 "gate-$T.log" >> SHA256SUMS)
echo "new copy: $(($(wc -l < "$HOLD/gate-$T.log"))) lines, in the hold folder as gate-$T.log"
if intact; then
  echo copies on hold: $OK of $ALL match their checksums
else
  echo COPIES CHANGED: only $OK of $ALL copies on hold match their checksums
fi
