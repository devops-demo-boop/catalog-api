#!/bin/sh
# Dashboard refresh check (teammate WIP).
# The sales dashboard refreshes one panel per region at the same time.
# This script does the same against the local stack, then prints each panel's
# result, the peak /dev/shm usage, a data check, and appends one summary line to
# refresh-results.txt next to this script.
# Usage: sh /reports/refresh.sh [region ...]   (default: all four regions)
REGIONS=${*:-north south east west}
DIR=$(dirname "$0")
PIDS=""
for r in $REGIONS; do
  psql -X -d example -v ON_ERROR_STOP=1 -v region="$r" -f "$DIR/report.sql" > "/tmp/panel-$r.log" 2>&1 &
  PIDS="$PIDS $!"
done
running() { for p in $PIDS; do kill -0 "$p" 2>/dev/null && return 0; done; return 1; }
peak=0
while running; do
  used=$(df -m /dev/shm | awk 'NR==2 {print $3}')
  [ "$used" -gt "$peak" ] && peak=$used
  sleep 0.2
done
wait
cap=$(df -m /dev/shm | awk 'NR==2 {print $2}')
ok=0; total=0; slowest=0
for r in $REGIONS; do
  total=$((total + 1))
  if grep -q ERROR "/tmp/panel-$r.log"; then
    echo "panel $r: FAILED  $(grep -m1 ERROR "/tmp/panel-$r.log" | sed 's/.*ERROR: *//')"
  else
    ok=$((ok + 1))
    ms=$(grep 'Time:' "/tmp/panel-$r.log" | tail -1 | awk '{printf "%d", $2}')
    [ "$ms" -gt "$slowest" ] && slowest=$ms
    echo "panel $r: ok in $((ms / 1000)).$(( (ms % 1000) / 100 )) s"
  fi
done
echo "peak /dev/shm used: $peak MB of $cap MB"
rows=$(psql -X -d example -tAc "SELECT count(*) FROM orders")
idx=$(psql -X -d example -tAc "SELECT count(*) FROM pg_indexes WHERE tablename = 'orders'")
con=$(psql -X -d example -tAc "SELECT count(*) FROM pg_constraint WHERE conrelid = 'orders'::regclass")
echo "data check: orders $rows rows, $idx indexes, $con constraints"
settings=$(grep -i '^SET' "$DIR/report.sql" | tr '\n' ' ')
line="$(date '+%Y-%m-%d %H:%M:%S') | panels ok: $ok/$total | slowest: $((slowest / 1000)).$(( (slowest % 1000) / 100 )) s | peak shm: $peak MB of $cap MB | report settings: ${settings:-default}"
echo "$line" >> "$DIR/refresh-results.txt" 2>/dev/null || echo "(could not write refresh-results.txt)"
[ "$total" -eq 1 ] && { echo; cat "/tmp/panel-$REGIONS.log"; }
exit 0
