# Log collector (security team, Ines)

We hand over the code only: collector.py. Please write the image and the
service for it in this project yourselves, and keep collector.py as it is.

What it does: it listens for syslog lines on UDP port 514 and appends every
line it receives, with the time and the sender's address, to the file
gate.log in the folder /evidence. It only appends. It never reads back,
changes or deletes a line.

What it needs:

- Python: the same pinned image as the portal, python:3.12.8-alpine. It
  runs with: python collector.py
- It must run as user 10001, never as root.
- A volume of its own, called evidence and mounted at /evidence, so the
  record outlives the container.
- An internal network of its own, called logs, with the subnet 10.40.3.0/24.
  The collector always has the fixed address 10.40.3.30 there. No other
  network and no published port.
- It restarts by itself unless someone stopped it on purpose.

Senders join the logs network and start after the collector. Anything that
speaks syslog over UDP can send, for example Docker's syslog logging driver,
or nginx itself with a syslog target in its access_log. Tag the lines with
the service name.
