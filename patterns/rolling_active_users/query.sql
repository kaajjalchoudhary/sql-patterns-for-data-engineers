-- Daily and rolling 7-day active users (DAU and WAU) for every calendar day.
-- A distinct count over a sliding window isn't supported by most engines, so join
-- each day to the logins in its trailing 7-day window and count distinct users.
-- The date spine keeps quiet days, which would otherwise vanish from the chart.
WITH bounds AS (
    SELECT min(login_date) AS first_day, max(login_date) AS last_day
    FROM logins
),
spine AS (
    SELECT CAST(day_ts AS DATE) AS day
    FROM (
        SELECT unnest(generate_series(
            CAST(first_day AS TIMESTAMP), CAST(last_day AS TIMESTAMP), INTERVAL 1 DAY
        )) AS day_ts
        FROM bounds
    ) AS days
)
SELECT
    spine.day,
    count(DISTINCT logins.user_id) FILTER (WHERE logins.login_date = spine.day) AS dau,
    count(DISTINCT logins.user_id) AS wau_7d
FROM spine
LEFT JOIN logins
    ON logins.login_date BETWEEN spine.day - INTERVAL 6 DAY AND spine.day
GROUP BY spine.day
ORDER BY spine.day
