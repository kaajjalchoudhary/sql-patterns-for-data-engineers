-- Rebuild the current full record from a feed of partial updates, where NULL means "unchanged".
-- last_value(... IGNORE NULLS) carries each column's latest known value forward on its own,
-- then QUALIFY keeps one row per customer: the newest one, which now has every column filled.
-- If NULL can also mean "cleared", the feed needs a changed-columns list; this pattern can't tell the two apart.
SELECT
    customer_id,
    updated_at AS last_updated_at,
    last_value(email IGNORE NULLS) OVER w AS email,
    last_value(city IGNORE NULLS) OVER w AS city,
    last_value(tier IGNORE NULLS) OVER w AS tier
FROM customer_updates
WINDOW w AS (
    PARTITION BY customer_id
    ORDER BY updated_at
    ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
)
QUALIFY row_number() OVER (PARTITION BY customer_id ORDER BY updated_at DESC) = 1
ORDER BY customer_id
