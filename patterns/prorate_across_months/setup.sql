-- Prepaid subscriptions with an inclusive service period, to be spread over calendar months.
CREATE TABLE subscriptions (subscription_id VARCHAR, start_date DATE, end_date DATE, amount DECIMAL(10, 2));
INSERT INTO subscriptions VALUES
    ('S1', '2025-01-15', '2025-03-14', 590.00),
    ('S2', '2025-02-01', '2025-02-28', 300.00),
    ('S3', '2025-03-20', '2025-04-08', 100.00),
    ('S4', '2025-01-02', '2025-03-08', 100.00);
