"""Security team's log collector (Ines).

Takes syslog lines over UDP on port 514 from the containers on its network
and appends each one, with the time it arrived and the sender's address, to
/evidence/gate.log on the evidence volume. Nothing on the network can read,
change or delete what is already kept: the collector only ever appends.
"""
import re
import socket
import time

PRI = re.compile(rb"^<\d+>")

sock = socket.socket(socket.AF_INET, socket.SOCK_DGRAM)
sock.bind(("0.0.0.0", 514))
print("collector: listening on udp 514, keeping lines in /evidence/gate.log", flush=True)

with open("/evidence/gate.log", "ab", buffering=0) as store:
    while True:
        data, (addr, _) = sock.recvfrom(65535)
        line = PRI.sub(b"", data.strip())
        stamp = time.strftime("%Y-%m-%d %H:%M:%S", time.gmtime())
        entry = "{} from {}: {}".format(stamp, addr, line.decode(errors="replace"))
        store.write(entry.encode() + b"\n")
        print(entry, flush=True)
