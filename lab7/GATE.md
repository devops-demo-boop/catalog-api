# A shell in the gate (security team, Ines, 2026-12-22)

## What we found

- The gate ends TLS, so every staff password passes through it in clear
  text. The login record now lives outside the gate (LOGS.md), so we asked
  the next question: what can someone do once they have a shell in the gate?
- Our replay (checks/gatecheck.sh) gets a root shell in the gate, as our
  wipe test in logcheck does. From there it adds one settings file, adds one
  line to the gate's settings and loads them without a restart. The next
  staff login lands in a file inside the gate, password included.
- Nothing in the gate's state shows it from the outside: the gate stays up,
  every login works, and the change stays in the gate until it is recreated.

## Limits

1. A shell in the gate must not be able to change or add any settings file,
   so there is nothing new for it to load.
2. The gate may write only where nginx shows that it needs to, and nothing
   written there may outlive a recreation of the gate.
3. Everything in LOGS.md stays true: every attempt in the gate's Logs tab
   and kept by the collector, and no log file inside the gate for anyone to
   empty.
4. Everything in TLS.md and KEYS.md stays true, and staff log in as before.
5. The gate image and its settings file, the load balancer block and its
   profiles, the collector and the portal code stay as they are.

## Check

`sh checks/gatecheck.sh` gets a root shell in the gate, tries to add and
change settings and load them, lists the folders it can write, then logs in
one staff member over TLS and looks for the password inside the gate.
