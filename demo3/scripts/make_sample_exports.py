"""Write the sample raw exports used by the notebooks into data/raw/.

The real exports come from the analytics warehouse; these sample files have the
same columns and roughly the same size, so the notebooks can run offline.
The output is deterministic: every run writes exactly the same bytes.
"""
import csv
import os

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
OUT = os.path.join(ROOT, "data", "raw")
CITIES = [row["name"] for row in csv.DictReader(open(os.path.join(ROOT, "data", "cities.csv")))]
FILES = ["lookups-2024-q1.csv", "lookups-2024-q2.csv", "lookups-2024-q3.csv"]
ROWS_PER_FILE = 1_000_000

os.makedirs(OUT, exist_ok=True)
for f, name in enumerate(FILES):
    with open(os.path.join(OUT, name), "w", newline="") as fh:
        w = csv.writer(fh, lineterminator="\n")
        w.writerow(["request_id", "day", "city", "client", "latency_ms", "status"])
        for i in range(ROWS_PER_FILE):
            n = f * ROWS_PER_FILE + i
            w.writerow([
                f"req-{n:09d}",
                f"2024-{(f * 3 + i % 3) + 1:02d}-{i % 28 + 1:02d}",
                CITIES[(n * 7) % len(CITIES)],
                f"client-{(n * 13) % 977:04d}",
                (n * 37) % 900 + 12,
                "200" if n % 23 else "404",
            ])
    print("wrote", os.path.join("data", "raw", name), os.path.getsize(os.path.join(OUT, name)) // 1_000_000, "MB")
