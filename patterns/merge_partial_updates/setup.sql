CREATE TABLE customer_updates (
    customer_id INTEGER,
    updated_at TIMESTAMP,
    email VARCHAR,
    city VARCHAR,
    tier VARCHAR
);
-- The first row per customer is the insert; later rows carry only the columns that changed.
INSERT INTO customer_updates VALUES
    (1, '2025-05-01 09:00:00', 'a@example.com', 'Berlin', 'silver'),
    (1, '2025-05-03 10:00:00', NULL, 'Hamburg', NULL),
    (1, '2025-05-07 08:30:00', 'a.new@example.com', NULL, NULL),
    (2, '2025-05-02 11:00:00', 'b@example.com', NULL, 'bronze'),
    (2, '2025-05-06 12:00:00', NULL, NULL, 'gold'),
    (3, '2025-05-04 15:00:00', 'c@example.com', 'Munich', 'silver');
