# Site key leak (security team, Ines, 2026-12-21)

## What happened

- A copy of this project folder, with certs/portal.key in it, was found on
  the shared drive that every site laptop can read. We treat the site key as
  known to an attacker: with it, anyone can pose as portal.site.test.
- The platform team revoked the portal certificate and issued a new key and
  certificate (PLATFORM-KEYS.md).
- At tonight's shift change, staff machines start checking the new
  revocation list. Before that, the gate must send the new certificate.

## Limits

1. A staff machine that trusts only the site CA and checks tonight's
   revocation list must accept the gate and log in.
2. The night shift clocks in all the time: no staff connection may go
   unanswered while the key is switched.
3. The leaked key must be gone from the project folder, and the new key may
   sit in one place only: certs/portal.key.
4. Everything in TLS.md stays true.
5. The load balancer block, its profiles and the portal code stay as they are.

## Check

`sh checks/keycheck.sh` shows the certificates the gate sends, one staff
login with tonight's revocation list, how many staff connections a watcher
saw since the last check, and where site keys sit in the project folder.
The first run starts the watcher, a container named after the project with
"-watch" at the end.
