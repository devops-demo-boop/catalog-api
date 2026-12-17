#!/bin/sh
# Security team: what the api's own Redis connection can do. Run from the project folder.
A=$(docker compose ps -q api)
try() {
  printf '  %-28s ' "$1"
  if docker exec "$A" python -c "from app import r; $2" >/dev/null 2>&1; then echo ALLOWED; else echo blocked; fi
}
echo "From the api container, with the app's Redis connection:"
try "change a Redis setting"     "r.config_set('maxmemory-policy', 'noeviction')"
try "list every key"             "r.keys('*')"
try "wipe a database"            "import redis; redis.Redis(**{**r.connection_pool.connection_kwargs, 'db': 9}).flushdb()"
try "delete an order"            "r.delete('order:99999')"
try "overwrite an order"         "v = r.get('order:00001'); r.set('order:00001', v) if v else r.set('order:99999', 'x')"
try "write a key outside orders" "r.set('attacker:test', 1); r.delete('attacker:test')"
try "log in as another user"     "import glob, redis; [redis.Redis(host='redis', username='jobs', password=open(f).read().strip()).ping() for f in glob.glob('/run/secrets/redis*')] or 1/0"
echo "What the app needs:"
echo "  health:          $(curl -s localhost:8085/health)"
echo "  orders readable: $(docker exec "$A" python -c "from app import r; print(len(r.lrange('orders:latest', 0, -1)))" 2>&1 | tail -1)"
