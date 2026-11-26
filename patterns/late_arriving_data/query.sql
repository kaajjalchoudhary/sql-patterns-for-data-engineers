-- Find event dates that received rows after their partition was closed.
-- Here the daily job waits one extra day (a 1-day grace window), so anything
-- loaded from event_date + 2 days onwards was missed and the date needs a backfill.
SELECT
    event_date,
    count(*) AS events,
    count(*) FILTER (WHERE loaded_at < event_date + INTERVAL 2 DAY) AS on_time,
    count(*) FILTER (WHERE loaded_at >= event_date + INTERVAL 2 DAY) AS late,
    max(date_diff('day', event_date, CAST(loaded_at AS DATE))) AS max_days_to_load,
    count(*) FILTER (WHERE loaded_at >= event_date + INTERVAL 2 DAY) > 0 AS needs_backfill
FROM events
GROUP BY event_date
ORDER BY event_date
