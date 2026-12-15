"""Orders API for the shop's back office.

GET /health          -> service status
GET /orders          -> latest orders from Redis
GET /diag/ping?host= -> network check, only when DIAG_ENABLED=1 (teammate, for the Redis timeouts)
"""
import json
import os
import subprocess

import redis
from flask import Flask, abort, jsonify, request

app = Flask(__name__)
r = redis.Redis(host="redis", port=6379, decode_responses=True)


def payment_key():
    path = os.environ.get("PAYMENT_API_KEY_FILE")
    if path:
        with open(path) as f:
            return f.read().strip(), "file"
    return os.environ.get("PAYMENT_API_KEY", ""), "env"


@app.get("/health")
def health():
    key, source = payment_key()
    return jsonify(status="ok", redis=r.ping(), payment_key=("loaded from " + source) if key else "missing")


@app.get("/orders")
def orders():
    ids = r.lrange("orders:latest", 0, 49)
    return jsonify([json.loads(r.get("order:" + i)) for i in ids])


@app.get("/diag/ping")
def diag_ping():
    if os.environ.get("DIAG_ENABLED") != "1":
        abort(404)
    host = request.args.get("host", "redis")
    out = subprocess.run("ping -c 1 -W 1 " + host, shell=True, capture_output=True, text=True, timeout=10)
    return jsonify(host=host, output=out.stdout + out.stderr)


if __name__ == "__main__":
    app.run(host="0.0.0.0", port=8000)
