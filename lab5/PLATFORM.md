# Site load balancer (platform team)

Every site runs the same load balancer block (service lb in compose.yaml).
Its profiles are in lb/. This site uses the profile lb/http.conf.

- Staff machines are on the site network 10.40.1.0/24. The load balancer is
  10.40.1.10 on that network.
- The load balancer passes every request on to the site's gate over the dmz
  network, and adds the client's address at the end of the X-Forwarded-For
  header.
- Please do not change the load balancer block or its profiles. Ask us.

## The client's address at the gate

Sites that need the client's address at their gate use nginx's real IP module.
Our standard lines for the gate's server block:

    set_real_ip_from 10.0.0.0/8;
    real_ip_header X-Forwarded-For;
    real_ip_recursive on;

10.0.0.0/8 covers all our internal networks, also at sites with two load
balancer tiers.
