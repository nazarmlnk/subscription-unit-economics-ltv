DROP TABLE IF EXISTS payments CASCADE;
DROP TABLE IF EXISTS users CASCADE;
DROP TABLE IF EXISTS marketing_spend CASCADE;

CREATE TABLE marketing_spend (
    spend_month DATE NOT NULL,
    channel VARCHAR(50) NOT NULL,
    ad_spend NUMERIC(12, 2) NOT NULL,
    impressions INTEGER NOT NULL,
    clicks INTEGER NOT NULL,
    PRIMARY KEY (spend_month, channel)
);

CREATE TABLE users (
    user_id INTEGER PRIMARY KEY,
    signup_date DATE NOT NULL,
    cohort_month DATE NOT NULL,
    channel VARCHAR(50) NOT NULL,
    platform VARCHAR(20) NOT NULL,
    plan_type VARCHAR(20) NOT NULL,
    is_trial_started BOOLEAN NOT NULL,
    is_converted_to_paid BOOLEAN NOT NULL
);

CREATE TABLE payments (
    payment_id INTEGER PRIMARY KEY,
    user_id INTEGER NOT NULL REFERENCES users(user_id),
    payment_date DATE NOT NULL,
    billing_month_num INTEGER NOT NULL,
    gross_amount NUMERIC(10, 2) NOT NULL,
    store_fee_rate NUMERIC(5, 4) NOT NULL,
    net_revenue NUMERIC(10, 2) NOT NULL,
    refund_flag BOOLEAN NOT NULL
);

CREATE INDEX idx_users_cohort_channel ON users (cohort_month, channel, platform, plan_type);
CREATE INDEX idx_payments_user_id ON payments (user_id);
CREATE INDEX idx_payments_billing_month ON payments (billing_month_num);

\copy marketing_spend FROM 'data/raw/marketing_spend.csv' WITH (FORMAT csv, HEADER true);
\copy users FROM 'data/raw/users.csv' WITH (FORMAT csv, HEADER true);
\copy payments FROM 'data/raw/payments.csv' WITH (FORMAT csv, HEADER true);

SELECT 'marketing_spend' AS table_name, COUNT(*) AS rows_cnt FROM marketing_spend
UNION ALL
SELECT 'users', COUNT(*) FROM users
UNION ALL
SELECT 'payments', COUNT(*) FROM payments;
