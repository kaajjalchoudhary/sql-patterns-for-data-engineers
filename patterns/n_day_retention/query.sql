-- Day-1 and day-7 retention per signup date.
-- Exact-day retention counts users active on exactly day N after signup;
-- "day 7+" (unbounded retention) counts users who came back on day 7 or any day after.
-- The LEFT JOIN keeps users with no activity in the denominator, and count(DISTINCT ...)
-- stops repeat visits on the same day from counting twice.
WITH per_signup_day AS (
    SELECT
        s.signup_date,
        count(DISTINCT s.user_id) AS signups,
        count(DISTINCT a.user_id) FILTER (WHERE date_diff('day', s.signup_date, a.activity_date) = 1) AS day1_users,
        count(DISTINCT a.user_id) FILTER (WHERE date_diff('day', s.signup_date, a.activity_date) = 7) AS day7_users,
        count(DISTINCT a.user_id) FILTER (WHERE date_diff('day', s.signup_date, a.activity_date) >= 7) AS day7_plus_users
    FROM signups AS s
    LEFT JOIN activity AS a ON a.user_id = s.user_id
    GROUP BY s.signup_date
)
SELECT
    signup_date,
    signups,
    day1_users,
    round(day1_users / signups, 3) AS day1_retention,
    day7_users,
    round(day7_users / signups, 3) AS day7_retention,
    day7_plus_users
FROM per_signup_day
ORDER BY signup_date
