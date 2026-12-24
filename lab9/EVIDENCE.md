# The kept record was wiped (security team, Ines, 2026-12-28)

## What happened

- On Sunday at 03:00 the platform team redeployed the site, as they do every
  week (PLATFORM-REDEPLOY.md). After that, the collector's record started
  empty: the guessing night, and every targeted account HR was still working
  through, were gone from the site. We only had an old copy from Friday.
- Nothing failed and nobody was warned: the stack came back up, every check
  passed, and the collector kept writing new lines into a new, empty record.

## Limits

1. The kept record must survive the platform's redeploy, run exactly as they
   run it.
2. The collector must keep writing into the record that already holds every
   earlier line: no second record, no line lost, nothing to merge by hand.
3. Only the collector may write the record, and the collector must not be
   able to change anything else: its own files read-only, every Linux
   capability dropped, no way to gain new privileges.
4. The record must not sit in the project folder: copies of this folder go
   to every site and once ended up on the shared drive (KEYS.md).
5. Everything in LOGS.md, AUDIT.md, GATE.md, TLS.md and KEYS.md stays true.
6. The platform's redeploy commands, the portal code, the load balancer
   block and its profiles, the collector's code and the gate's settings
   stay as they are.
7. If the collector ever writes into an empty record again, Docker Desktop
   must show it on the collector itself, without anyone running a check.

## Legal hold

Before every redeploy we keep a dated copy of the record with its checksum,
in a hold folder in the home folder of the Docker host, outside the project
folder: `sh checks/holdcopy.sh`. The Friday copy above was made with it.
Each run also tells us whether the record still starts with every line of
the last copy, and whether every copy on hold still matches its checksum.
An empty copy must never become the last copy on hold.

## Check

`sh checks/keptcheck.sh` shows which volume the collector writes to, whether
the platform's redeploy would remove it, how many lines it holds and when
its first line was kept, and every other evidence volume on the Docker host.
