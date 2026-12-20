# Post-incident hardening (security team, 2026-12-15)

Follow-up to the 2026-12-14 incident on the api container (see INCIDENT.md and
evidence/). The injection is closed, but during the incident the attacker was
root in the container, rewrote /app/start.sh and dropped files in /tmp.
Assume the next bug gets them a shell again: it must not be worth anything.

For the api service:

1. Runs as a non-root user, uid and gid 10001.
2. Root filesystem read-only. A writable path only if the app proves it needs one.
3. No Linux capabilities: drop all, add one back only if a feature proves it needs it.
4. no-new-privileges.
5. Limits: memory 128 MB, at most 64 processes. CPU stays at 1.
6. Support needs the network check back on (DIAG_ENABLED=1) for the Redis
   timeouts. Turn it on only together with 1-5, and it must still answer.

Settings for 1-5, to add under the api service in compose.yaml, right after
`cpus: 1.0`:

```yaml
    user: "10001:10001"
    read_only: true
    cap_drop: [ALL]
    security_opt: [no-new-privileges]
    mem_limit: 128m
    pids_limit: 64
```

Re-run `sh checks/replay.sh` from the project folder after every change.
Done when every attacker step is blocked, no capability is left, and /health,
the network check and the 200 orders in Redis still work.
