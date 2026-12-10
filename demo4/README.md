# Statement export (demo4)

Month-end customer statements for the billing team.

- `api` (port 8084) queues one statement job per account in `app/customers.csv`
  and waits for the worker.
  - `POST /batch` is the real month-end export into `exports/2026-11`. The mailer
    emails every complete statement in that folder to the customer, so running
    it again emails all 40 customers again.
  - `POST /trial` runs the same 40 jobs into `exports/trial`, which the mailer
    ignores. Use it for load tests.
  - Every run prints a summary and appends one line to `results/batch-results.txt`.
- `worker` takes jobs from the Redis queue and writes one CSV statement per
  account to the `exports` volume. A statement is first written as `.csv.part`
  and renamed to `.csv` when it is complete.
- `redis` holds the job queue (in memory only).

## Resource budget (dev laptops and CI)

- The whole stack must fit in 1 GB of memory. The worker gets 256 MB
  (`mem_limit`) and no swap (`memswap_limit` equals `mem_limit`), so it fails
  the same way as in production.
- Memory alerts fire when a container's peak passes 80% of its limit.
- An export of the 40 statements must finish inside the batch window
  (`BATCH_WINDOW_S`, 20 s on this stack).

## Notes

- 2026-11-28: worker threads raised from 1 to 8 so the export finishes faster
  (trial on a laptop, first line of `results/batch-results.txt`).
- 2026-12-01: platform team added the worker memory limit from the budget above.
- 2026-12-01: November month-end run. Billing says some customers got no
  statement, but every container shows as running.
