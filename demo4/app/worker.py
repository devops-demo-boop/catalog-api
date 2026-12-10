"""Statement export worker.

Takes statement jobs from the Redis queue and writes one CSV statement per
customer account into the job's folder on the exports volume.
Each thread handles one job at a time (WORKER_CONCURRENCY threads).
"""
import csv
import glob
import json
import os
import threading
import time

import redis

ROW_BYTES = 100            # memory per loaded transaction row
RENDER_S_PER_100K = 0.30   # time to total and format 100k rows

r = redis.Redis.from_url(os.environ.get("REDIS_URL", "redis://redis:6379/0"))
CONCURRENCY = int(os.environ.get("WORKER_CONCURRENCY", "1"))
EXPORTS = "/exports"


def cgroup_mb(name):
    try:
        raw = open(f"/sys/fs/cgroup/{name}").read().strip()
    except OSError:
        return 0
    return 0 if raw == "max" else int(raw) // (1024 * 1024)


def load_transactions(count):
    # Same memory profile as the ledger query: fetchall() keeps every row
    # of the month in memory until the statement is written.
    time.sleep(0.05)
    return b"x" * (count * ROW_BYTES)


def export(job):
    name, account, count = job["customer"], job["account"], int(job["transactions"])
    part = f"{job['dir']}/statement-{account}-{name}.csv.part"
    with open(part, "w") as f:
        f.write("account,customer,month,transactions,total\n")
        started = time.time()
        rows = load_transactions(count)
        time.sleep(count / 100_000 * RENDER_S_PER_100K)
        f.write(f"{account},{name},2026-11,{count},{count * 37 % 100_000}.00\n")
        loaded_mb = len(rows) // (1024 * 1024)
        del rows
    os.rename(part, part[:-5])
    print(f"done  {name:<17} {count:>7,} rows  {loaded_mb:>3} MB  {time.time() - started:.1f} s", flush=True)


def run_thread():
    while True:
        _, raw = r.brpop("jobs")
        job = json.loads(raw)
        r.hset("inflight", job["account"], time.time())
        print(f"start {job['customer']}", flush=True)
        try:
            export(job)
        except OSError as e:
            print(f"error {job['customer']}: {e}", flush=True)
            continue
        r.hdel("inflight", job["account"])
        r.incr("done")


def recover_partials():
    # Re-queue every statement that a killed worker left half-written.
    with open("customers.csv") as f:
        accounts = {row["account"]: row for row in csv.DictReader(f)}
    partials = sorted(glob.glob(f"{EXPORTS}/*/statement-*.csv.part"))
    for part in partials:
        folder, name = os.path.split(part)
        account = "-".join(name.split("-")[1:3])
        os.remove(part)
        r.lpush("jobs", json.dumps({**accounts[account], "dir": folder}))
    print(f"recovered {len(partials)} unfinished statements", flush=True)


def watch_memory():
    # Publishes the highest memory use of this container for the batch report.
    while True:
        current = max(cgroup_mb("memory.current"), cgroup_mb("memory.peak"))
        if current > int(r.get("mem_peak") or 0):
            r.set("mem_peak", current)
        time.sleep(0.1)


if __name__ == "__main__":
    os.makedirs(EXPORTS, exist_ok=True)
    r.set("worker_concurrency", CONCURRENCY)
    r.set("mem_max", cgroup_mb("memory.max"))
    r.incr("worker_starts")
    print(f"worker started: {CONCURRENCY} threads, memory limit {cgroup_mb('memory.max') or 'none'} MB", flush=True)
    threading.Thread(target=watch_memory, daemon=True).start()
    # TODO: turn on when the worker is ready for it
    # recover_partials()
    for _ in range(CONCURRENCY):
        threading.Thread(target=run_thread, daemon=True).start()
    while True:
        time.sleep(60)
