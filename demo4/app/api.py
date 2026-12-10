"""Statement export API.

POST /batch  real month-end export into exports/<EXPORT_MONTH>. The mailer
             sends every complete statement in that folder to the customer.
POST /trial  the same 40 jobs into exports/trial, which the mailer ignores
             (load tests). Both wait for the worker, print a summary and
             append one line to /results/batch-results.txt.
GET  /       health check.
"""
import csv
import glob
import json
import os
import time
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

import redis

r = redis.Redis.from_url(os.environ.get("REDIS_URL", "redis://redis:6379/0"))
WINDOW_S = float(os.environ.get("BATCH_WINDOW_S", "20"))
MONTH = os.environ.get("EXPORT_MONTH", "2026-11")
EXPORTS = "/exports"
RESULTS = "/results/batch-results.txt"


def run_batch(kind):
    folder = f"{EXPORTS}/{MONTH}" if kind == "month-end" else f"{EXPORTS}/trial"
    os.makedirs(folder, exist_ok=True)
    for old in glob.glob(f"{folder}/statement-*"):
        os.remove(old)
    r.delete("jobs", "inflight", "done", "mem_peak", "worker_starts")
    with open("customers.csv") as f:
        jobs = list(csv.DictReader(f))
    started = time.time()
    for job in jobs:
        r.lpush("jobs", json.dumps({**job, "dir": folder}))
    total = len(jobs)
    while True:
        time.sleep(0.25)
        done = int(r.get("done") or 0)
        elapsed = time.time() - started
        if done == total or elapsed > WINDOW_S + 5:
            r.delete("jobs")  # stop the batch at the end of the window
            break
    lost = total - done
    restarts = int(r.get("worker_starts") or 0)
    peak = int(r.get("mem_peak") or 0)
    limit = int(r.get("mem_max") or 0)
    threads = int(r.get("worker_concurrency") or 0)
    statements = len(glob.glob(f"{folder}/statement-*.csv"))
    partial = len(glob.glob(f"{folder}/statement-*.part"))
    met = "met" if lost == 0 and elapsed <= WINDOW_S else "MISSED"
    limit_txt = f"{limit} MB" if limit else "no limit"
    pct = f" ({peak * 100 // limit}%)" if limit else ""
    peak_txt = f"{peak} MB of {limit_txt}{pct}"
    if restarts:
        peak_txt = "unknown, the worker restarted during the batch"
    summary = (
        f"{kind} export to {folder}: {total} statements, worker concurrency {threads}\n"
        f"done {done} of {total}, lost {lost}, worker restarts {restarts}\n"
        f"elapsed {elapsed:.1f} s, batch window {WINDOW_S:.0f} s: {met}\n"
        f"worker memory peak: {peak_txt}\n"
        f"{folder}: {statements} statements, {partial} partial files\n"
    )
    line = (
        f"{time.strftime('%Y-%m-%d %H:%M')} | {kind} | concurrency {threads} | done {done}/{total} | lost {lost}"
        f" | restarts {restarts} | {elapsed:.1f} s | window {met} | peak {peak_txt}\n"
    )
    with open(RESULTS, "a") as f:
        f.write(line)
    return summary


class Handler(BaseHTTPRequestHandler):
    def do_GET(self):
        self.reply(200, "statement export api: ok\n")

    def do_POST(self):
        kinds = {"/batch": "month-end", "/trial": "trial"}
        if self.path not in kinds:
            return self.reply(404, "not found\n")
        self.reply(200, run_batch(kinds[self.path]))

    def reply(self, code, text):
        body = text.encode()
        self.send_response(code)
        self.send_header("Content-Type", "text/plain")
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)


if __name__ == "__main__":
    print("statement export api listening on :8080", flush=True)
    ThreadingHTTPServer(("", 8080), Handler).serve_forever()
