# Keeping the gate's login log (security team, Ines, 2026-12-21)

## What happened

- HR asked for the full record of the password guessing night: every attempt
  with its time and the machine's real address.
- The gate's log only goes back to the last time the gate container was
  created. Every rebuild of the gate since the guessing night, and the key
  switch, started a new container and its log started empty.
- The log of a container is kept by Docker with the container. If someone
  breaks into the gate, it is also the first thing they would want to remove.

## Limits

1. Every login attempt the gate sees, with its time and the real address,
   must be kept outside the gate and survive any rebuild or recreation of it.
2. Nothing inside the gate may change or delete what has been kept, and
   every kept line must show the address of the container that sent it on
   the logs network, so nothing else on the Docker host can pass a line off
   as the gate's.
3. The gate's Logs tab must keep showing every attempt with the real address,
   as it does today: the site team watches it during each shift.
4. Use our collector (collector/), unchanged. It must only be reachable on
   its own internal network, and no port may be published.
5. Everything in TLS.md and KEYS.md stays true. The load balancer block, its
   profiles and the portal code stay as they are.

## Check

`sh checks/logcheck.sh` replays 10 guesses from the attacker's machine over
TLS, counts them in the gate's Logs tab and in the collector, then recreates
the gate as every rebuild does, wipes every log file it can find inside the
new gate, and counts again.
