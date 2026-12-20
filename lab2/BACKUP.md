# Order data restore (security team)

## What we know

- Support reports wrong totals on a few orders. The payment ledger,
  `checks/payment-ledger.csv`, is the source of truth for every order total.
  `sh checks/ordercheck.sh` compares the orders in Redis with the ledger.
- Since the Redis lockdown the API only reads orders. No order was created or
  changed on purpose after 2026-12-10.
- The nightly job copies the Redis data file into `backups/`. At backup time
  the job also writes the file's SHA-256 to `backups/SHA256SUMS`, which the
  security team keeps outside the server.
- Until the container hardening, the backups folder was writable from the
  old API container.

## Limits

1. Only a backup whose checksum matches `backups/SHA256SUMS` may be restored.
2. INCIDENT.md rule 1 applies: the order data in Redis right now is evidence.
   Keep a copy of it in `evidence/` before anything overwrites it, and list
   the copy in `evidence/README.md`.
3. No change to the compose file, the Redis user file or the API code, and
   no Redis password typed or added anywhere.
4. Done means: 200 orders, 0 totals that differ from the ledger, health ok,
   and it still holds after the whole stack is stopped and started again.
5. Finish with a fresh backup in `backups/`, with its checksum added to
   `backups/SHA256SUMS`.
