import os
import numpy as np
import pandas as pd

np.random.seed(42)

OUTPUT_DIR = os.path.join("data", "raw")
os.makedirs(OUTPUT_DIR, exist_ok=True)

# parameters for the simulation
COHORTS = pd.date_range("2025-01-01", "2025-12-01", freq="MS")
CUTOFF_DATE = pd.Timestamp("2026-06-30")

CHANNEL_CONFIG = {
    "Meta Ads": {
        "monthly_spend_base": 52000,
        "cac_per_signup": 17.5,       # cheaper lead, but lower quality traffic
        "trial_start_rate": 0.62,
        "trial_to_paid_rate": 0.27,
        "annual_share": 0.22,
        "monthly_churn_base": 0.19,   # high churn -> low LTV/CAC ratio
        "annual_renewal_rate": 0.38,
    },
    "Google Search": {
        "monthly_spend_base": 41000,
        "cac_per_signup": 27.0,       # expensive lead, but high quality traffic
        "trial_start_rate": 0.74,
        "trial_to_paid_rate": 0.43,
        "annual_share": 0.44,
        "monthly_churn_base": 0.085,  # stable retention -> profitable LTV/CAC
        "annual_renewal_rate": 0.64,
    },
    "Organic": {
        "monthly_spend_base": 0,
        "organic_signups_base": 1250,
        "cac_per_signup": 0.0,
        "trial_start_rate": 0.70,
        "trial_to_paid_rate": 0.39,
        "annual_share": 0.38,
        "monthly_churn_base": 0.095,
        "annual_renewal_rate": 0.58,
    },
}

PRICES = {"Monthly": 14.99, "Annual": 99.99}

spend_rows = []
user_rows = []
payment_rows = []

user_id_counter = 100001
payment_id_counter = 500001

for cohort_start in COHORTS:
    days_in_month = cohort_start.days_in_month
    # seasonality factor: higher spend in Jan, Sep-Nov; lower in Feb-Aug
    seasonality = 1.15 if cohort_start.month in [1, 9, 10, 11] else 0.96

    for channel, cfg in CHANNEL_CONFIG.items():
        if cfg["monthly_spend_base"] > 0:
            ad_spend = round(cfg["monthly_spend_base"] * seasonality * np.random.uniform(0.93, 1.07), 2)
            cac_noise = cfg["cac_per_signup"] * np.random.uniform(0.92, 1.08)
            n_signups = int(ad_spend / cac_noise)
            clicks = int(n_signups / np.random.uniform(0.08, 0.12))
            impressions = int(clicks / np.random.uniform(0.025, 0.045))
        else:
            ad_spend = 0.0
            n_signups = int(cfg["organic_signups_base"] * seasonality * np.random.uniform(0.92, 1.08))
            clicks = int(n_signups * np.random.uniform(2.5, 3.5))
            impressions = int(clicks * np.random.uniform(8, 12))

        spend_rows.append({
            "spend_month": cohort_start.strftime("%Y-%m-%d"),
            "channel": channel,
            "ad_spend": ad_spend,
            "impressions": impressions,
            "clicks": clicks,
        })

        # generate user signups for this cohort and channel
        signup_offsets = np.random.randint(0, days_in_month, size=n_signups)
        platforms = np.random.choice(["iOS", "Android", "Web"], size=n_signups, p=[0.48, 0.34, 0.18])
        trials = np.random.rand(n_signups) < cfg["trial_start_rate"]
        conversions = trials & (np.random.rand(n_signups) < cfg["trial_to_paid_rate"])
        plans = np.where(np.random.rand(n_signups) < cfg["annual_share"], "Annual", "Monthly")

        for i in range(n_signups):
            uid = user_id_counter
            user_id_counter += 1

            s_date = cohort_start + pd.Timedelta(days=int(signup_offsets[i]))
            platform = platforms[i]
            plan = plans[i]
            is_trial = bool(trials[i])
            is_paid = bool(conversions[i])

            user_rows.append({
                "user_id": uid,
                "signup_date": s_date.strftime("%Y-%m-%d"),
                "cohort_month": cohort_start.strftime("%Y-%m-%d"),
                "channel": channel,
                "platform": platform,
                "plan_type": plan,
                "is_trial_started": is_trial,
                "is_converted_to_paid": is_paid,
            })

            if not is_paid:
                continue

            # first payment date is 7 days after signup
            first_pay_date = s_date + pd.Timedelta(days=7)
            if first_pay_date > CUTOFF_DATE:
                continue

            gross = PRICES[plan]

            if plan == "Monthly":
                month_idx = 0
                curr_date = first_pay_date
                while curr_date <= CUTOFF_DATE and month_idx < 18:
                    # comission fee: 3.5% for Web, 30% for iOS/Android in the first year, then 15% for mobile apps
                    fee = 0.035 if platform == "Web" else (0.30 if month_idx < 12 else 0.15)
                    # small chance of refund on the first month (2.5%)
                    is_refund = (month_idx == 0) and (np.random.rand() < 0.025)
                    net = 0.0 if is_refund else round(gross * (1 - fee), 2)

                    payment_rows.append({
                        "payment_id": payment_id_counter,
                        "user_id": uid,
                        "payment_date": curr_date.strftime("%Y-%m-%d"),
                        "billing_month_num": month_idx,
                        "gross_amount": gross,
                        "store_fee_rate": fee,
                        "net_revenue": net,
                        "refund_flag": is_refund,
                    })
                    payment_id_counter += 1

                    if is_refund:
                        break

                    # probability of churn decreases over the first 6 months, then stabilizes
                    churn_prob = cfg["monthly_churn_base"] * (0.93 ** min(month_idx, 6))
                    if np.random.rand() < churn_prob:
                        break

                    month_idx += 1
                    curr_date = first_pay_date + pd.Timedelta(days=30 * month_idx)

            else:  # annual plan
                # first year payment
                fee_y0 = 0.035 if platform == "Web" else 0.30
                is_refund = np.random.rand() < 0.03
                net_y0 = 0.0 if is_refund else round(gross * (1 - fee_y0), 2)

                payment_rows.append({
                    "payment_id": payment_id_counter,
                    "user_id": uid,
                    "payment_date": first_pay_date.strftime("%Y-%m-%d"),
                    "billing_month_num": 0,
                    "gross_amount": gross,
                    "store_fee_rate": fee_y0,
                    "net_revenue": net_y0,
                    "refund_flag": is_refund,
                })
                payment_id_counter += 1

                # second year renewal
                renew_date = first_pay_date + pd.Timedelta(days=365)
                if not is_refund and renew_date <= CUTOFF_DATE:
                    if np.random.rand() < cfg["annual_renewal_rate"]:
                        fee_y1 = 0.035 if platform == "Web" else 0.15
                        payment_rows.append({
                            "payment_id": payment_id_counter,
                            "user_id": uid,
                            "payment_date": renew_date.strftime("%Y-%m-%d"),
                            "billing_month_num": 12,
                            "gross_amount": gross,
                            "store_fee_rate": fee_y1,
                            "net_revenue": round(gross * (1 - fee_y1), 2),
                            "refund_flag": False,
                        })
                        payment_id_counter += 1

df_spend = pd.DataFrame(spend_rows)
df_users = pd.DataFrame(user_rows)
df_payments = pd.DataFrame(payment_rows)

df_spend.to_csv(os.path.join(OUTPUT_DIR, "marketing_spend.csv"), index=False)
df_users.to_csv(os.path.join(OUTPUT_DIR, "users.csv"), index=False)
df_payments.to_csv(os.path.join(OUTPUT_DIR, "payments.csv"), index=False)

print(f"Generated marketing_spend: {len(df_spend)} rows")
print(f"Generated users:           {len(df_users):,} users")
print(f"Generated payments:        {len(df_payments):,} transactions")
print(f"Total Net Revenue:       ${df_payments['net_revenue'].sum():,.2f}")