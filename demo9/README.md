# Back-office orders API (demo5)

- `api`: Flask app on port 8085, reads the latest orders from Redis.
- `redis`: order data in the `redis-data` volume.
- The payment provider key is used by the API to issue refunds.

Run: `docker compose up -d --build`, then `curl localhost:8085/health`.

## Notes

- 2026-12-09 (Dana): Redis timeouts from the API. Turned on the network check
  (`DIAG_ENABLED`) so support can ping Redis from the API container:
  `curl "localhost:8085/diag/ping?host=redis"`. Turn it off when done.
- 2026-12-14: CPU alert on the api container, stuck at its full CPU limit.
  Support says the back office feels slow. Nobody deployed anything today.
