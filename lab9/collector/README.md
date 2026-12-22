# Log collector (security team, Ines)

The collector keeps every syslog line it receives on UDP port 514 in
/evidence/gate.log on its own volume, with the time and the sender's address.
It only appends. Only containers on the logs network can reach it.

Service block for compose.yaml, under services:

  collector:
    build: collector
    volumes:
      - evidence:/evidence
    networks:
      logs:
        ipv4_address: 10.40.3.30
    restart: unless-stopped

Network and volume, at the end of compose.yaml (logs goes under networks:):

  logs:
    internal: true
    ipam:
      config:
        - subnet: 10.40.3.0/24
volumes:
  evidence: {}

A service that sends lines joins the logs network and starts after the
collector (collector in its depends_on).

nginx can send its access log here itself, with this line in a server block:

    access_log syslog:server=collector:514,tag=gate main;
