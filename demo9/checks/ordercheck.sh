#!/bin/sh
# Security team: compare the order totals in Redis with the payment ledger. Run from the project folder.
A=$(docker compose ps -q api)
NOW=$(mktemp)
docker exec "$A" python -c "
import json
from app import r
for i in r.lrange('orders:latest', 0, -1):
    o = json.loads(r.get('order:' + i))
    print(o['id'] + ',' + format(o['total'], '.2f'))
" > "$NOW" 2>/dev/null
echo "Orders in Redis: $(wc -l < "$NOW" | tr -d ' ')"
awk -F, 'NR == FNR { if (FNR > 1) ledger[$1] = $2; next }
  ledger[$1] != $2 { bad = bad sprintf("  order %s: Redis %s, ledger %s\n", $1, $2, ledger[$1]); n++ }
  END { printf "Totals that differ from the payment ledger: %d\n%s", n, bad }' checks/payment-ledger.csv "$NOW"
echo "Health: $(curl -s localhost:8085/health)"
rm -f "$NOW"
