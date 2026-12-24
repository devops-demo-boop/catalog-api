# Court booking API of the sports hall: lists the free court slots.
# Standard library only. Talks to PostgreSQL with the plain wire protocol
# (SCRAM-SHA-256 login, simple queries), so the image needs no extra package.
import base64, hashlib, hmac, json, os, socket, struct
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

DB = dict(host=os.environ["DB_HOST"], user=os.environ["DB_USER"],
          password=os.environ["DB_PASSWORD"], dbname=os.environ["DB_NAME"])


def _msg(kind, body):
    return kind + struct.pack("!I", len(body) + 4) + body


def _read(sock):
    head = b""
    while len(head) < 5:
        part = sock.recv(5 - len(head))
        if not part:
            raise ConnectionError("database closed the connection")
        head += part
    kind, size = head[:1], struct.unpack("!I", head[1:])[0] - 4
    body = b""
    while len(body) < size:
        body += sock.recv(size - len(body))
    return kind, body


def query(sql):
    sock = socket.create_connection((DB["host"], 5432), timeout=5)
    try:
        start = b"user\0" + DB["user"].encode() + b"\0database\0" + DB["dbname"].encode() + b"\0\0"
        sock.sendall(struct.pack("!II", len(start) + 8, 196608) + start)
        nonce = base64.b64encode(os.urandom(18)).decode()
        first = "n=,r=" + nonce
        rows, cols = [], []
        while True:
            kind, body = _read(sock)
            if kind == b"R":
                code = struct.unpack("!I", body[:4])[0]
                if code == 10:  # SASL: start SCRAM-SHA-256
                    data = ("n,," + first).encode()
                    sock.sendall(_msg(b"p", b"SCRAM-SHA-256\0" + struct.pack("!I", len(data)) + data))
                elif code == 11:  # server first message
                    server = body[4:].decode()
                    f = dict(x.split("=", 1) for x in server.split(","))
                    salted = hashlib.pbkdf2_hmac("sha256", DB["password"].encode(),
                                                 base64.b64decode(f["s"]), int(f["i"]))
                    ckey = hmac.new(salted, b"Client Key", "sha256").digest()
                    final = "c=biws,r=" + f["r"]
                    auth = ",".join([first, server, final]).encode()
                    sig = hmac.new(hashlib.sha256(ckey).digest(), auth, "sha256").digest()
                    proof = bytes(a ^ b for a, b in zip(ckey, sig))
                    sock.sendall(_msg(b"p", (final + ",p=" + base64.b64encode(proof).decode()).encode()))
                elif code not in (0, 12):
                    raise ConnectionError("unsupported login method %d" % code)
            elif kind == b"Z" and not cols:
                sock.sendall(_msg(b"Q", sql.encode() + b"\0"))
                cols = None
            elif kind == b"T":
                n = struct.unpack("!H", body[:2])[0]
                cols, pos = [], 2
                for _ in range(n):
                    end = body.index(b"\0", pos)
                    cols.append(body[pos:end].decode())
                    pos = end + 19
            elif kind == b"D":
                n, pos, row = struct.unpack("!H", body[:2])[0], 2, []
                for _ in range(n):
                    size = struct.unpack("!i", body[pos:pos + 4])[0]
                    pos += 4
                    row.append(None if size < 0 else body[pos:pos + size].decode())
                    pos += max(size, 0)
                rows.append(dict(zip(cols, row)))
            elif kind == b"E":
                raise ConnectionError(body.decode(errors="replace"))
            elif kind == b"Z":
                return rows
    finally:
        sock.close()


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        if self.path == "/api/health":
            self.send_json({"ok": True})
        elif self.path == "/api/slots":
            try:
                rows = query("SELECT c.name AS court, s.day, s.starts AS time FROM slots s "
                             "JOIN courts c ON c.id = s.court_id WHERE NOT s.booked "
                             "ORDER BY s.id")
                self.send_json({"free": len(rows), "slots": rows})
            except (OSError, ConnectionError) as e:
                self.send_json({"error": str(e)}, 502)
        else:
            self.send_json({"error": "not found"}, 404)

    def send_json(self, data, status=200):
        body = json.dumps(data).encode()
        self.send_response(status)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, fmt, *args):
        print("api: " + fmt % args, flush=True)


if __name__ == "__main__":
    print("api: listening on port 8000", flush=True)
    ThreadingHTTPServer(("0.0.0.0", 8000), Handler).serve_forever()
