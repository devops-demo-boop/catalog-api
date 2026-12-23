#!/bin/sh
# Legal hold (security team, Ines): before every redeploy, a dated copy of the
# kept record with its checksum, in a hold folder outside the project folder.
# Tells whether the record still starts with every line of the last copy, and
# whether every copy still matches its checksum.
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
kept() { docker run --rm -v "$P"_evidence:/v:ro --entrypoint cat $TOOL /v/gate.log 2>/dev/null; }

mkdir -p "$HOLD"
LAST=$(ls "$HOLD"/gate-*.log 2>/dev/null | tail -1)
if [ -n "$LAST" ]; then
  N=$(($(wc -l < "$LAST")))
  if kept | head -n "$N" | cmp -s - "$LAST"; then
    echo "the record still starts with all $N lines of the last copy"
  else
    echo "LINES MISSING: the record no longer starts with the $N lines of the last copy"
  fi
fi

T=$(date +%Y%m%d-%H%M%S)
kept > "$HOLD/gate-$T.log"
(cd "$HOLD" && shasum -a 256 "gate-$T.log" >> SHA256SUMS)
echo "new copy: $(($(wc -l < "$HOLD/gate-$T.log"))) lines, in the hold folder as gate-$T.log"
OK=$(cd "$HOLD" && shasum -a 256 -c SHA256SUMS 2>/dev/null | grep -c ': OK$')
echo "copies on hold: $OK of $(($(wc -l < "$HOLD/SHA256SUMS"))) match their checksums"
