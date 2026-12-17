# Incident rules (security team)

1. Contain first, but never destroy evidence. Before a suspicious container is
   removed or rebuilt, keep:
   - a snapshot image of the container, tagged `evidence/<service>:<date>`;
   - its logs, saved to `evidence/<service>-logs.txt`.
2. Every secret the attacker could have read is treated as leaked and replaced.
3. The service is only back when the cause is closed and it is proven clean:
   no unknown process, no unknown file in the container, and the request the
   attacker used no longer works.
4. Order data in Redis must stay intact.
