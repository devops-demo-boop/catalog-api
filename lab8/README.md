# Staff portal, second warehouse

Warehouse staff log in here to see their shift plan and to clock in.

- `portal`: the login and shift app (Python), on the internal app network.
- `gate`: nginx in front of the portal, owned by the site team.
- `lb`: the platform team's site load balancer; staff machines reach it on the
  site network (10.40.1.0/24).

Run: `docker compose up -d --build`
