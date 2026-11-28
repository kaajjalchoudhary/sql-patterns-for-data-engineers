-- Fill missing readings by drawing a straight line between the nearest known
-- values before and after, weighted by time rather than by row position.
-- Gaps at the start or end of a series have no second point, so they stay NULL
-- (forward fill them instead if that suits the metric).
WITH neighbours AS (
    SELECT
        sensor,
        ts,
        temp,
        last_value(CASE WHEN temp IS NOT NULL THEN ts END IGNORE NULLS) OVER w_prev AS prev_ts,
        last_value(temp IGNORE NULLS) OVER w_prev AS prev_temp,
        first_value(CASE WHEN temp IS NOT NULL THEN ts END IGNORE NULLS) OVER w_next AS next_ts,
        first_value(temp IGNORE NULLS) OVER w_next AS next_temp
    FROM readings
    WINDOW
        w_prev AS (PARTITION BY sensor ORDER BY ts ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW),
        w_next AS (PARTITION BY sensor ORDER BY ts ROWS BETWEEN CURRENT ROW AND UNBOUNDED FOLLOWING)
)
SELECT
    sensor,
    ts,
    temp,
    CASE
        WHEN temp IS NOT NULL THEN temp
        WHEN prev_ts IS NULL OR next_ts IS NULL THEN NULL
        ELSE round(
            prev_temp + (next_temp - prev_temp)
                * (epoch(ts) - epoch(prev_ts)) / (epoch(next_ts) - epoch(prev_ts)),
            2
        )
    END AS temp_filled
FROM neighbours
ORDER BY sensor, ts
