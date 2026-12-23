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

## Legal hold

Before every redeploy we keep a dated copy of the record with its checksum,
in a hold folder in the home folder of the Docker host, outside the project
folder: `sh checks/holdcopy.sh`. Each run also tells us whether the record
still starts with every line of the last copy, and whether every copy still
matches its checksum. The Friday copy above was made with it.

## Check

`sh checks/keptcheck.sh` shows which volume the collector writes to, whether
the platform's redeploy would remove it, how many lines it holds and when
its first line was kept, and every other evidence volume on the Docker host.

## Findings

- The weekly redeploy removed the record: after
  it the record had 0 lines, and holdcopy said
  lines were missing. Only the hold copy kept them.
- The platform's note made a second, empty record
  called evidence. It is deleted.
- The record is now an external volume named after
  the project. A dry run of the redeploy no longer
  removes it.
- The collector is read-only, drops every
  capability and cannot gain new privileges.
- After a real redeploy, the record still starts
  with every line of the last copy, and every copy
  matches its checksum.
