"""Staff portal of the second warehouse: shift plans and clock-in for warehouse staff.

POST /login   user=<name>&password=<password> -> 200 when correct, 401 when not
GET  /health  -> ok
"""
import hashlib
import hmac
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler
from urllib.parse import parse_qs

USERS = {}
with open("/app/users.txt") as f:
    for line in f:
        name, salt, digest = line.strip().split(":")
        USERS[name] = (salt, digest)


def password_ok(name, password):
    if name not in USERS:
        return False
    salt, digest = USERS[name]
    given = hashlib.pbkdf2_hmac("sha256", password.encode(), salt.encode(), 100000).hex()
    return hmac.compare_digest(given, digest)


class Portal(BaseHTTPRequestHandler):
    def reply(self, code, text):
        body = (text + "\n").encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path == "/health":
            self.reply(200, "ok")
        else:
            self.reply(404, "not found")

    def do_POST(self):
        if self.path != "/login":
            return self.reply(404, "not found")
        size = int(self.headers.get("Content-Length", 0))
        form = parse_qs(self.rfile.read(size).decode())
        name = form.get("user", [""])[0]
        if password_ok(name, form.get("password", [""])[0]):
            self.reply(200, "welcome " + name)
        else:
            self.reply(401, "wrong user or password")

    def log_message(self, fmt, *args):
        pass


if __name__ == "__main__":
    ThreadingHTTPServer(("0.0.0.0", 8000), Portal).serve_forever()
