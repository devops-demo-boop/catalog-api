# Shipping container logs (platform team, 2026-12-21)

Our standard for every site: services keep printing their log to the
container output, and Docker ships that output to the log collector with its
syslog logging driver. Add this block to the service in compose.yaml:

    logging:
      driver: syslog
      options:
        syslog-address: "udp://collector:514"
        tag: gate

With the driver, the Logs tab in Docker Desktop keeps working, because Docker
also keeps a local copy of the output.
