# Network isolation (security team, 2026-12-16)

Second follow-up to the 2026-12-14 incident (see INCIDENT.md and HARDENING.md).
During the incident the attacker in the api container could open connections
to the internet, which is the way a stolen key leaves, and Redis answered any
container on the stack's network.

For this stack:

1. api and redis cannot open connections to the internet.
2. Redis answers only the api: no other container, new or existing.
3. The back office keeps using http://localhost:8085.
4. The network check and the 200 orders in Redis still work.
5. Everything in HARDENING.md stays in place.

Isolated network for api and redis, to add at the end of compose.yaml:

```yaml
networks:
  back:
    internal: true
```

The platform team's standard edge container, for a stack that needs one. It
joins the stack's default network and its own isolated network `web`, shared
only with the service behind it. Service, to add under `services:`:

```yaml
  edge:
    image: alpine/socat:1.8.0.1
    command: TCP-LISTEN:8000,fork,reuseaddr TCP:api:8000
    user: "10001:10001"
    read_only: true
    cap_drop: [ALL]
    ports:
      - "8085:8000"
    networks: [default, web]
```

Network, to add under `networks:`:

```yaml
  web:
    internal: true
```

Run `sh checks/netcheck.sh` from the project folder after every change.
Done when api and redis cannot reach the internet, no other container reaches
Redis, and port 8085, the network check and the 200 orders still work.
