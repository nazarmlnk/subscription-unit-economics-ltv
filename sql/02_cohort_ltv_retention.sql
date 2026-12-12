CREATE OR REPLACE VIEW vw_cohort_ltv_curve AS
WITH month_spine AS (
    SELECT generate_series(0, 12) AS month_num
),
cohort_sizes AS (
    SELECT
        cohort_month,
        channel,
        platform,
        plan_type,
        COUNT(*) AS signups_cnt,
        COUNT(*) FILTER (WHERE is_converted_to_paid) AS paid_users_cnt
    FROM users
    GROUP BY 1, 2, 3, 4
),
valid_cohort_months AS (
    SELECT
        c.cohort_month,
        c.channel,
        c.platform,
        c.plan_type,
        m.month_num,
        c.signups_cnt,
        c.paid_users_cnt
    FROM cohort_sizes c
    CROSS JOIN month_spine m
    WHERE (c.cohort_month + (m.month_num * INTERVAL '1 month')) <= DATE '2026-06-01'
),
monthly_payments AS (
    SELECT
        u.cohort_month,
        u.channel,
        u.platform,
        u.plan_type,
        p.billing_month_num AS month_num,
        COUNT(DISTINCT p.user_id) FILTER (WHERE NOT p.refund_flag) AS active_paying_users,
        COALESCE(SUM(p.net_revenue) FILTER (WHERE NOT p.refund_flag), 0) AS incremental_net_rev
    FROM users u
    JOIN payments p ON u.user_id = p.user_id
    WHERE p.billing_month_num <= 12
    GROUP BY 1, 2, 3, 4, 5
)
SELECT
    v.cohort_month,
    v.channel,
    v.platform,
    v.plan_type,
    v.month_num,
    v.signups_cnt,
    v.paid_users_cnt,
    COALESCE(mp.active_paying_users, 0) AS active_paying_users,
    ROUND(100.0 * COALESCE(mp.active_paying_users, 0) / NULLIF(v.paid_users_cnt, 0), 2) AS paid_retention_pct,
    COALESCE(mp.incremental_net_rev, 0) AS incremental_net_rev,
    SUM(COALESCE(mp.incremental_net_rev, 0)) OVER (
        PARTITION BY v.cohort_month, v.channel, v.platform, v.plan_type
        ORDER BY v.month_num
    ) AS cumulative_net_rev,
    ROUND(
        SUM(COALESCE(mp.incremental_net_rev, 0)) OVER (
            PARTITION BY v.cohort_month, v.channel, v.platform, v.plan_type
            ORDER BY v.month_num
        ) / NULLIF(v.signups_cnt, 0),
        2
    ) AS cum_ltv_per_signup,
    ROUND(
        SUM(COALESCE(mp.incremental_net_rev, 0)) OVER (
            PARTITION BY v.cohort_month, v.channel, v.platform, v.plan_type
            ORDER BY v.month_num
        ) / NULLIF(v.paid_users_cnt, 0),
        2
    ) AS cum_ltv_per_paid
FROM valid_cohort_months v
LEFT JOIN monthly_payments mp
    ON v.cohort_month = mp.cohort_month
    AND v.channel = mp.channel
    AND v.platform = mp.platform
    AND v.plan_type = mp.plan_type
    AND v.month_num = mp.month_num;
