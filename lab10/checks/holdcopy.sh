#!/bin/sh
# Legal hold (Ines): before every redeploy, a dated copy of the kept record with
# its checksum, outside the project folder. Run from the project folder.
P="$(basename "$(pwd)")"
HOLD="$HOME/evidence-hold/$P"
docker volume inspect "$P"_evidence >/dev/null 2>&1 || { echo "no volume ${P}_evidence, nothing to copy"; exit; }
kept() { docker run --rm -v "$P"_evidence:/v:ro --entrypoint cat curlimages/curl:8.11.1 /v/gate.log; }
mkdir -p "$HOLD"
LAST=$(ls "$HOLD"/gate-*.log 2>/dev/null | tail -1)
if [ -n "$LAST" ]; then
  N=$(wc -l < "$LAST")
  if kept | head -n "$N" | cmp -s - "$LAST"; then echo "the record still starts with all $N lines of the last copy"
  else echo "LINES MISSING: the record no longer starts with the last copy"; fi
fi
T=$(date +%Y%m%d-%H%M%S)
kept > "$HOLD/gate-$T.log"
(cd "$HOLD" && shasum -a 256 "gate-$T.log" >> SHA256SUMS)
echo "new copy: $(wc -l < "$HOLD/gate-$T.log") lines in $HOLD/gate-$T.log"
OK=$(cd "$HOLD" && shasum -a 256 -c SHA256SUMS 2>/dev/null | grep -c ': OK$')
echo "copies on hold: $OK of $(wc -l < "$HOLD/SHA256SUMS") match their checksums"
