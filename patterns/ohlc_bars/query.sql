-- Daily open, high, low, close and volume bars from a raw trade or reading feed.
-- arg_min/arg_max pick the price at the earliest and latest timestamp in one
-- pass, so rows can arrive in any order and no window or self-join is needed.
SELECT
    symbol,
    CAST(ts AS DATE) AS day,
    arg_min(price, ts) AS open_price,
    max(price) AS high_price,
    min(price) AS low_price,
    arg_max(price, ts) AS close_price,
    sum(qty) AS volume
FROM trades
GROUP BY symbol, CAST(ts AS DATE)
ORDER BY symbol, day
