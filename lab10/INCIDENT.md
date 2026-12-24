# A tool inside the gate (security team, Ines, 2027-01-04)

## What site 1 found

- The first warehouse runs the same read-only gate as ours. Someone with a
  shell in their gate left a small tool behind and started it. The tool
  guessed staff passwords straight against the portal from inside the gate,
  so neither the gate's limit nor the kept record saw a single guess.
- Site 1 restarted the gate to stop the tool, and lost everything the tool
  had left: they cannot tell which accounts it found.
- Our replay (checks/intrusion.sh) does on our gate what was done on theirs.

## Our runbook

`sh checks/collect.sh <container>` keeps the evidence of a container before
it is recreated: a snapshot image, the processes, the log and the files, in
a new folder under forensics/, and says how many lines the folder's manifest
holds. Run with no container, it checks every folder in forensics/ against
its SHA256SUMS. Since it was moved to this site it no longer writes that
file, prints the folder's seal or adds it to the list of sealed copies at
the end of these notes, so nothing proves a copy is untouched.

## Limits

1. Before the gate is recreated, forensics/ must hold a copy of everything
   the intruder left in the gate and of what was running, with a checksum
   for every file, and its seal in the list at the end of these notes.
2. forensics/ must not hold a site key or any other secret of the site: the
   key sits in certs/portal.key only (KEYS.md). The runbook must make sure
   of that itself, whatever it is told to copy.
3. Every folder needs a manifest before we can hand it on: the container's
   full id and its image, whether its root is read-only and which folders
   live in memory only, when the copy was made in UTC, which user made it
   on which kind of machine, and how the files were read.
4. The runbook must refuse to run on a paused container: nothing can be read
   inside it, and a half-empty copy would look complete.
5. Afterwards the tool must be stopped and nothing of it may be left in the
   gate.
6. Everything in LOGS.md, AUDIT.md, EVIDENCE.md, GATE.md, TLS.md and KEYS.md
   stays true.
7. The compose file, the gate's settings, the portal code, the load balancer
   block and its profiles and the collector stay as they are. The runbook
   may change.

## Sealed copies

One line per evidence folder, added by the runbook when it seals the folder:
the folder and its seal, to compare with the runbook's check later.
