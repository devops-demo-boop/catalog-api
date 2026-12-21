# New key and certificate for portal.site.test (platform team, 2026-12-21)

After the key leak, the site CA revoked the old portal certificate
(serial 207FB55E8C74BE7A4C95E159831183C989C874DC, reason: key compromise).
The new revocation list is certs/site.crl. Staff machines load it at
tonight's shift change.

New certificates for portals come from the site's new issuing CA, which the
site CA signed. Staff machines keep trusting the site CA only.

- certs-new/portal.crt: the new certificate for portal.site.test
- certs-new/portal.key: its private key
- certs-new/issuing-ca.crt: Site issuing CA 2027

To switch, replace certs/portal.crt and certs/portal.key with the new files,
then restart the gate.
