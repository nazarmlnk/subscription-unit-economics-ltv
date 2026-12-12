CREATE OR REPLACE VIEW vw_channel_unit_economics AS
WITH cohort_spend AS (
    SELECT
        spend_month AS cohort_month,
        channel,
        SUM(ad_spend) AS total_spend,
        SUM(impressions) AS impressions,
        SUM(clicks) AS clicks
    FROM marketing_spend
    GROUP BY 1, 2
),
user_funnel AS (
    SELECT
        cohort_month,
        channel,
        COUNT(*) AS signups,
        COUNT(*) FILTER (WHERE is_trial_started) AS trials,
        COUNT(*) FILTER (WHERE is_converted_to_paid) AS paid_users
    FROM users
    GROUP BY 1, 2
),
user_net_rev AS (
    SELECT
        u.cohort_month,
        u.channel,
        COALESCE(SUM(p.net_revenue) FILTER (WHERE NOT p.refund_flag), 0) AS realized_net_revenue,
        COUNT(p.payment_id) FILTER (WHERE p.refund_flag) AS refunds_cnt
    FROM users u
    LEFT JOIN payments p ON u.user_id = p.user_id
    GROUP BY 1, 2
)
SELECT
    f.cohort_month,
    f.channel,
    s.total_spend,
    f.signups,
    f.trials,
    f.paid_users,
    ROUND(100.0 * f.trials / NULLIF(f.signups, 0), 2) AS signup_to_trial_pct,
    ROUND(100.0 * f.paid_users / NULLIF(f.trials, 0), 2) AS trial_to_paid_pct,
    ROUND(100.0 * f.paid_users / NULLIF(f.signups, 0), 2) AS overall_cr_pct,
    ROUND(s.total_spend / NULLIF(f.signups, 0), 2) AS cac_per_signup,
    ROUND(s.total_spend / NULLIF(f.paid_users, 0), 2) AS paid_cac,
    r.realized_net_revenue,
    ROUND(r.realized_net_revenue / NULLIF(f.signups, 0), 2) AS realized_ltv_per_signup,
    ROUND(r.realized_net_revenue / NULLIF(f.paid_users, 0), 2) AS realized_ltv_per_paid,
    ROUND((r.realized_net_revenue - s.total_spend), 2) AS net_contribution_margin,
    CASE
        WHEN s.total_spend > 0 THEN ROUND(r.realized_net_revenue / s.total_spend, 2)
        ELSE NULL
    END AS realized_roas
FROM user_funnel f
JOIN cohort_spend s
    ON f.cohort_month = s.cohort_month AND f.channel = s.channel
LEFT JOIN user_net_rev r
    ON f.cohort_month = r.cohort_month AND f.channel = r.channel;

SELECT
    channel,
    SUM(total_spend) AS total_spend,
    SUM(signups) AS total_signups,
    SUM(paid_users) AS total_paid_users,
    ROUND(100.0 * SUM(paid_users) / SUM(signups), 2) AS avg_cr_pct,
    ROUND(SUM(total_spend) / NULLIF(SUM(paid_users), 0), 2) AS avg_paid_cac,
    SUM(realized_net_revenue) AS total_net_revenue,
    ROUND(SUM(realized_net_revenue) / SUM(paid_users), 2) AS avg_realized_paid_ltv,
    ROUND(SUM(realized_net_revenue) - SUM(total_spend), 2) AS net_profit_loss,
    CASE
        WHEN SUM(total_spend) > 0 THEN ROUND(SUM(realized_net_revenue) / SUM(total_spend), 2)
        ELSE NULL
    END AS ltv_to_cac_ratio
FROM vw_channel_unit_economics
GROUP BY channel
ORDER BY total_net_revenue DESC;
