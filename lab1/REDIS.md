# Redis access (security team, 2026-12-16)

Third follow-up to the 2026-12-14 incident (see INCIDENT.md, HARDENING.md and
NETWORK.md). Redis now answers only the api. We still cannot tell what the
attacker did in Redis while they had a shell in the api, and support says some
order totals looked wrong that day. `checks/redischeck.sh` runs from inside
the api with the app's own Redis connection and shows what an attacker there
can do today.

What must hold:

1. With a shell in the api, nobody may change or delete an order, read or
   write anything outside the orders, change Redis settings or wipe data.
2. Restore drill next week: Redis is rebuilt from an empty volume. The 200
   demo orders must load on their own when the stack starts, without anyone
   typing a password.
3. No Redis password in compose.yaml, in environment variables or in Inspect.
   Credentials live only as files under secrets/, like the payment key.
4. /health, the back office order list and the network check keep working.
   Everything in HARDENING.md and NETWORK.md stays, also for any new container.

Platform notes:

- redis/users.acl is our Redis user file. It holds the on-call admin and the
  platform's jobs user (for one-shot jobs) as hashes only; the jobs password
  is in secrets/redis_jobs.txt. The default user is what every connection
  without a login gets, and today it may run anything.
- To make Redis load the file, add to the redis service in compose.yaml,
  right after its image line:

```yaml
    command: redis-server --aclfile /etc/redis/users.acl
```

  and under its volumes, after the redis-data line:

```yaml
      - ./redis/users.acl:/etc/redis/users.acl:ro
```

Run `sh checks/redischeck.sh` from the project folder after every change.
