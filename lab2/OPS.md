# Site watchdog and Docker access (site ops and security team)

The second warehouse runs this stack (project `lab1`) from the clean candidate
image. Compose does not restart a container that is running but no longer
answers, so the site ops team added a watchdog: `ops/compose.yaml` (project
`lab1-ops`) and `ops/watchdog.sh`. Every 5 seconds it checks the back office
health through the edge, and after 3 failed checks in a row it restarts
`lab1-api-1`. To restart the api, it was given the host's Docker socket.

Security review, 2026-12-19: the watchdog image ships a full Docker client,
and whoever can talk to the Docker engine of this host controls every
container on it. `sh checks/sockcheck.sh` runs from a shell inside the
watchdog and shows what such a shell can do.

## Limits

1. A shell in the watchdog must not list containers, copy files out of any
   container, run commands in one or start new containers.
   `sh checks/sockcheck.sh` must end with "OK".
2. The watchdog keeps its job: when the back office stops answering, its log
   shows "restarted lab1-api-1" after 3 failed checks.
3. The back office keeps http://localhost:8085, every order matches the
   ledger, and everything from the hardening, network, Redis, restore and
   shipping work stays.

## Platform team's socket proxy

The platform's standard Docker API proxy, for a service that needs Docker
access. Every API section is closed until the service behind it needs it, and
the proxy's log shows each request it refused. A service behind the proxy
gets `DOCKER_HOST: tcp://docker-proxy:2375` instead of the socket. To add
under `services:` in `ops/compose.yaml`:

```yaml
  docker-proxy:
    image: tecnativa/docker-socket-proxy:v0.4.1
    volumes:
      - /var/run/docker.sock:/var/run/docker.sock:ro
    environment:
      CONTAINERS: 0
      POST: 0
    cap_drop: [ALL]
    security_opt: [no-new-privileges]
    restart: unless-stopped
```

Start the site tools with `docker compose -f ops/compose.yaml up -d` and run
`sh checks/sockcheck.sh` from the project folder after every change.
