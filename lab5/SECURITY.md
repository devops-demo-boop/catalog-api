# Password guessing on the staff portal (security team, Ines, 2026-12-19)

## What happened

- Last night, for hours, someone tried passwords for staff accounts on the
  portal.
- At the 06:00 shift change, staff who tried to log in got
  "429 Too Many Requests" and could not clock in.
- Tom's limit on the gate (gate/nginx.conf) has been live since 2026-12-12.
- In the gate's log, every attempt seems to come from the same address, so we
  do not know which machine to look at.

## Limits

1. One machine may try at most 5 logins a minute, plus a burst of 4.
2. Nobody may be slowed down because of attempts from another machine.
3. A forged address header must not get anyone around the limit.
4. The gate's log must show the real address behind every login attempt.
5. The load balancer block and its profiles stay as they are (PLATFORM.md).
   The portal code stays as it is.

## Check

`sh checks/logincheck.sh` replays the night from the attacker's machine, then
the same with a forged address header, then one staff login, all through the
load balancer. The limit remembers recent attempts, so run it right after the
gate has started.

## Findings

- Machine behind the guessing: 10.40.1.66, real address from the gate log
