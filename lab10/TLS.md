# Staff passwords on the site networks (security team, Ines, 2026-12-20)

## What we found

- During the audit, a capture on the load balancer's networks showed a staff
  member's password in clear text.
- Staff log in over plain HTTP, and the load balancer passes the login on in
  clear text.

## Limits

1. No staff password may be readable on the site network or the dmz network.
2. Staff log in over TLS only, and their machines check the certificate
   against the site CA. Plain HTTP logins must stop working.
3. Everything from the password guessing work stays true: at most 5 logins a
   minute per machine plus a burst of 4, nobody slowed down by another
   machine, no way around the limit with a forged address header, and the
   real address of every attempt in the gate's log.
4. The site's private key stays off the image layers and off every machine
   that does not end TLS.
5. The portal code stays as it is.

## Check

`sh checks/tlscheck.sh` replays the night over TLS, then one staff login over
TLS and one over plain HTTP while it captures on the load balancer's networks.
The limit remembers recent attempts, so run it right after the gate and the
load balancer have started.
