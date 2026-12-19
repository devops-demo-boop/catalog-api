"""Loads 200 demo orders into Redis if they are not there yet."""
import json
import redis

r = redis.Redis(host="redis", port=6379, username="jobs", password=open("/run/secrets/redis_jobs").read().strip(), decode_responses=True)
if not r.exists("orders:latest"):
    for i in range(1, 201):
        oid = f"{i:05d}"
        r.set("order:" + oid, json.dumps({"id": oid, "customer": f"customer-{i % 37:02d}", "total": round(10 + i * 1.37, 2)}))
        r.lpush("orders:latest", oid)
    print("seeded 200 orders")
