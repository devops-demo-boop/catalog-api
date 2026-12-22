# TLS for site portals (platform team, 2026-12-18)

The site certificate for portal.site.test is in certs/, issued by the site CA
(certs/site-ca.crt, already trusted on every staff machine).

The load balancer block stays the same. A site picks a profile by changing the
file name in the lb command in compose.yaml, then recreates lb:

- lb/tls-edge.conf: the load balancer ends TLS. Mount the certificate into lb:
  `- ./certs:/etc/nginx/certs:ro`
- lb/tls-pass.conf: the load balancer passes the encrypted connection to the
  gate's port 8443. The gate ends TLS.
- lb/tls-pass-proxy.conf: like tls-pass, and the gate gets a PROXY protocol
  line first. The gate's listen line must then say `proxy_protocol`.

When the gate ends TLS, mount certs/ into the gate the same way and add to its
server block:

    listen 8443 ssl;
    ssl_certificate /etc/nginx/certs/portal.crt;
    ssl_certificate_key /etc/nginx/certs/portal.key;

All TLS profiles listen on port 443 only. Plain HTTP stops at the site.
