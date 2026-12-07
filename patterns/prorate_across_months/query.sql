-- Spread each subscription's amount over the calendar months it covers, by days of service.
-- Rounding every month on its own can lose or gain a cent (S4 adds up to 99.99), so the
-- allocation rounds the running total instead and takes differences: the months then
-- always add up to the original amount exactly.
WITH months AS (
    SELECT subscription_id, start_date, end_date, amount, CAST(month_ts AS DATE) AS month_start
    FROM (
        SELECT
            *,
            unnest(generate_series(
                CAST(date_trunc('month', start_date) AS TIMESTAMP),
                CAST(date_trunc('month', end_date) AS TIMESTAMP),
                INTERVAL 1 MONTH
            )) AS month_ts
        FROM subscriptions
    ) AS expanded
),
days AS (
    SELECT
        subscription_id,
        month_start,
        CAST(amount AS DOUBLE) AS amount,
        date_diff('day', greatest(start_date, month_start), least(end_date, last_day(month_start))) + 1 AS days_in_month,
        date_diff('day', start_date, end_date) + 1 AS total_days
    FROM months
),
running AS (
    SELECT
        *,
        sum(days_in_month) OVER (
            PARTITION BY subscription_id ORDER BY month_start ROWS UNBOUNDED PRECEDING
        ) AS days_so_far
    FROM days
)
SELECT
    subscription_id,
    strftime(month_start, '%Y-%m') AS month,
    days_in_month,
    CAST(round(amount * days_in_month / total_days, 2) AS DECIMAL(10, 2)) AS naive_amount,
    CAST(round(amount * days_so_far / total_days, 2) AS DECIMAL(10, 2))
        - CAST(round(amount * (days_so_far - days_in_month) / total_days, 2) AS DECIMAL(10, 2)) AS allocated_amount
FROM running
ORDER BY subscription_id, month_start
