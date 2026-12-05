-- Sales dashboard panel: orders that the same customer repeated on the same day.
-- One panel per region; run with: psql -v region=north -f report.sql
-- Raised work_mem so the big hash join stays in memory instead of spilling to disk.
SET work_mem = '256MB';
\timing on
-- EXPLAIN
SELECT c.region, count(*) AS repeat_orders, sum(p.amount) AS revenue
FROM orders p
JOIN customers c ON c.id = p.customer_id
WHERE c.region = :'region'
  AND EXISTS (SELECT 1 FROM orders o
              WHERE o.customer_id = p.customer_id
                AND o.created_at = p.created_at
                AND o.id <> p.id)
GROUP BY c.region;
