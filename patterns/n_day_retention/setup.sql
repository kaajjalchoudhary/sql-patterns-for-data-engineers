CREATE TABLE signups (user_id VARCHAR, signup_date DATE);
INSERT INTO signups VALUES
    ('u1', '2025-06-01'), ('u2', '2025-06-01'), ('u3', '2025-06-01'),
    ('u4', '2025-06-02'), ('u5', '2025-06-02');

-- u2 is active twice on day 1, u3 skips day 7 but comes back on day 11, u5 never returns.
CREATE TABLE activity (user_id VARCHAR, activity_date DATE);
INSERT INTO activity VALUES
    ('u1', '2025-06-02'), ('u1', '2025-06-08'),
    ('u2', '2025-06-02'), ('u2', '2025-06-02'),
    ('u3', '2025-06-05'), ('u3', '2025-06-12'),
    ('u4', '2025-06-03'), ('u4', '2025-06-09'), ('u4', '2025-06-10');
