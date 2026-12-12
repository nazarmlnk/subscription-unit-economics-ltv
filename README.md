@'
# Subscription Unit Economics & 24M Monetization Simulator

End-to-end analytics project modeling cohort retention, 24-month Customer Lifetime Value (LTV), Customer Acquisition Cost (CAC) payback periods, and monetization growth scenarios across **70,420 users** (`16,270` paid subscribers).

🔗 **[Interactive Dashboard on Tableau Public](https://public.tableau.com/app/profile/nazar.melnyk/viz/SubscriptionUnitEconomics24MMonetizationSimulator/Dashboard1)**

![Dashboard Preview](dashboard/dashboard_preview.png)

---

## Key Business Findings

* **Baseline Performance:** `$1.15M` total marketing spend generated `16,270` paid subscribers with `$95.25` average predicted 24M LTV and **`$403,068`** in 24-month baseline net profit (`1.35x` blended ROAS).
* **Channel Unit Economics:**
  * **Google Search:** `$85.90` Paid CAC vs. `$111.39` 24M LTV (`1.30x` LTV/CAC) — reaches full payback at Month 12 upon annual subscription renewal.
  * **Meta Ads:** `$104.64` Paid CAC vs. `$71.97` 24M LTV (`0.69x` LTV/CAC) — unprofitable over a 24-month horizon due to steep early retention decay.
  * **Organic:** `$0.00` Paid CAC vs. `$106.80` 24M LTV.
* **What-If Growth Simulation (24M Net Profit):**
  * `0. Baseline (Current)`: **`$403,068`** (`+$0` | ROAS `1.35x`)
  * `1. Budget Reallocation`: **`$548,437`** (`+$145,369` | ROAS `1.56x`)
  * `2. Retention & Annual Boost`: **`$635,537`** (`+$232,469` | ROAS `1.55x`)
  * `3. Web2App Fee Optimization`: **`$534,800`** (`+$131,732` | ROAS `1.47x`)
  * `4. Combined Growth Strategy`: **`$925,820`** (`+$522,752` | ROAS `1.95x`)

---

## Tech Stack & Methodology

* **PostgreSQL (`sql/`):** Schema design, raw event ingestion, channel-level CAC/revenue aggregation, and cohort survival table construction.
* **Python (`notebooks/`, `src/`):** Synthetic subscription event generation, parametric **Weibull survival modeling** for multi-year cohort retention curves, cumulative 24M LTV forecasting, and scenario simulation (`pandas`, `numpy`, `scipy`, `sqlalchemy`).
* **Tableau Public (`data/tableau/`, `dashboard/`):** Interactive executive dashboard with cross-datasource channel filtering, CAC payback reference thresholds, and scenario comparison.

---

## Repository Structure

```text
├── dashboard/
│   └── dashboard_preview.png          # High-resolution export of the Tableau dashboard
├── data/
│   └── tableau/                       # Aggregated datasets powering Tableau visuals
│       ├── channel_ltv_cac_summary.csv
│       ├── cohort_ltv_curves.csv
│       └── what_if_scenarios.csv
├── notebooks/
│   └── ltv_and_monetization_modeling.ipynb
├── sql/
│   ├── 00_schema_and_load.sql
│   ├── 01_channel_unit_economics.sql
│   └── 02_cohort_ltv_retention.sql
└── src/
    └── generate_subscription_data.py
