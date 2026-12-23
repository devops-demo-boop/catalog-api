# Which accounts were targeted (security team, Ines, 2026-12-23)

## What HR asked

- HR wants to make every staff member whose account was targeted change
  their password. For that they need to know which account each guess was
  for, on the guessing night and on every night since.
- The kept record (LOGS.md) has the time, the real address and the answer
  of every login attempt, but not the account: the account is in the login
  form, and the gate does not write the form down.
- Last week a second machine, 10.40.1.68, guessed with its own tool. We
  copied its requests into our check as they arrived.
- HR's morning list is one command: sh checks/targets.sh. It reads the
  collector's record and prints every account that got wrong passwords
  with how many, every address and night, how many logins the gate refused
  as too large and how many guesses the limit slowed down. It finds the
  account in user= on each login line, and the rest as LOGS.md keeps it.

## Limits

1. Every guess the portal answers must show which account it was for, in
   the gate's Logs tab and in the collector.
2. Every login line must also show how large the request was and what the
   gate's limit did with it, so padded or slowed guesses stand out.
3. No password, not even a wrong guess, may be written anywhere: not in the
   Logs tab, not in the collector, not in a file inside the gate.
4. Everything in LOGS.md, GATE.md, TLS.md and KEYS.md stays true: run
   logcheck and gatecheck after the change.
5. The portal code, the load balancer block and its profiles, and the
   collector stay as they are. The gate's settings may change.

## Check

`sh checks/auditcheck.sh` replays 5 guesses from 10.40.1.67 and 5 from the
second machine's tool, one staff login, then looks for the account on every
line and for any password in the gate's Logs tab, in the collector and in
the files inside the gate. The limit remembers recent attempts, so run it
right after the gate has started.

## Findings

- Before the change no login line had an account.
- The second machine pads its form to about 60 KB.
  nginx kept such a form in a file in the gate: no
  account in the line, and the password in a file.
- A 1 MB buffer showed the account, but let each
  login hold 1 MB of the gate's memory.
- Login forms over 1 KB are now refused (413). A
  real login is under 200 bytes.
- No password is in the Logs tab, the collector or
  a file in the gate.
- HR: anna and joy were targeted. The 5 dash rows
  in the list are the tool's guesses before the fix.
