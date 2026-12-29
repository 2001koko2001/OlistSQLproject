# Olist Brazilian E-Commerce — End-to-End SQL Server Pipeline & Analysis

End-to-end analytics engineering and marketplace business analysis project built in **Microsoft SQL Server 2025 (17.0 / SSMS)** using the public Kaggle [**Brazilian E-Commerce Public Dataset by Olist**](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce).

The pipeline ingests raw CSV files into a `raw` staging layer, cleans and models **9 relational tables** in a `clean` schema, exposes **2 analytics-ready views** in a `gold` layer, validates cross-layer integrity (`R$ 0.00` variance across **99,441** orders and **R$ 15,843,553.24** total GMV), answers **7 core executive e-commerce questions** across **11 exported CSV result sets**, and generates an executive dashboard preview via Python (`build_dashboard.py`).

---

## Executive Snapshot (Delivered Orders)

| KPI | Verified Value | Context |
| :--- | ---: | :--- |
| **Delivered Orders** | **96,478** | **97.02%** of 99,441 total orders |
| **Delivered GMV** | **R$ 15,419,773.75** | R$ 13,221,498.11 product + R$ 2,198,275.64 freight |
| **Average Order Value (AOV)** | **R$ 159.83** | 2018 monthly range: R$ 147.39 – R$ 167.25 |
| **True Repeat Purchase Rate** | **3.00%** | 2,801 / 93,358 unique buyers (`customer_unique_id`) |
| **Average Customer Review** | **4.16 ★** | Across 95,824 reviewed delivered orders |
| **On-Time Delivery Rate** | **93.34%** | Remaining **6.66%** late orders drive **~32.5%** of all 1–2★ reviews |
| **Cross-State Freight Share** | **63.82%** of items | **R$ 23.63**/item (+75.7% vs. **R$ 13.45** same-state) |
| **Seller Concentration** | **82.29%** from Top 20% | 594 sellers drive >4/5 of delivered product revenue |

---

## Executive Dashboard

![Olist Executive Dashboard](Assets/dashboard_preview.png)

---

## Business Questions Answered (`07_business_analysis.sql`)

| # | Business Question | Exported Result File(s) | Headline Answer |
| :---: | :--- | :--- | :--- |
| **Q1** | **Growth & Seasonality:** How are delivered orders, GMV (product + freight), AOV, running GMV, and month-over-month growth trending over time? | `q1_monthly_gmv.csv` | **R$ 15.42M** cumulative GMV; **+143.4% YoY** (Jan–Aug 2018 vs. 2017), peaking in **Nov 2017** (Black Friday: **R$ 1.15M**, 7,289 orders). |
| **Q2** | **Fulfillment & Lead Times:** What share of orders reach each lifecycle status, and where do fulfillment days actually go (approval, seller prep, or carrier transit)? | `q2a_order_status_funnel.csv`<br>`q2b_delivery_lead_times.csv` | **97.02%** delivered; **carrier transit (`9.32` days)** accounts for **77.2%** of post-approval fulfillment time vs. `2.75` days seller prep and `9.65 hrs` approval. |
| **Q3** | **Delivery Delay vs. Reviews:** How sharply do average review scores and 1–2★ bad-review rates worsen as deliveries arrive late? | `q3_delay_vs_review.csv` | On-time orders average **4.29★** (`9.23%` bad). Late orders (`6.66%`) drive **~32.5% of all 1–2★ reviews**, plunging to **2.11★** at 4–7 days late and **1.70★** at 8+ days late (**8.6×** worse). |
| **Q4** | **Customer Retention & Value:** What is the true repeat purchase rate (by `customer_unique_id`), average recency, LTV, and revenue split across buyer tiers? | `q4a_retention_kpis.csv`<br>`q4b_customer_segments.csv` | Only **3.00%** repeat (`2,801 / 93,358` buyers). **`One-Time (R$150+)`** buyers generate **63.13%** of revenue with **R$ 330.25** avg LTV—higher than 2-order repeat buyers (`R$ 291.03`). |
| **Q5** | **Categories & Hero SKUs:** Which top 10 product categories drive revenue and shipping burden, and what are the top 3 individual products in each top 5 category? | `q5a_top_categories.csv`<br>`q5b_top_products_per_cat.csv` | Top 10 categories drive **62.43%** of product revenue. `health_beauty` leads (`R$ 1.23M`); `watches_gifts` has the best freight ratio (**8.42%**) vs. bulky `furniture_decor` (**23.65%**). |
| **Q6** | **Seller Concentration (Pareto):** How concentrated is delivered product revenue among the top 10% and top 20% of active sellers? | `q6_seller_pareto.csv` | **Top 10% (297 sellers) drive 67.11%** of revenue and **Top 20% (594 sellers) drive 82.29%**, confirming textbook 80/20 dependency risk. |
| **Q7** | **Payments & Shipping Routes:** What is the delivered payment-method mix (including split payments), and how much more expensive is cross-state vs. same-state shipping? | `q7a_payment_mix.csv`<br>`q7b_shipping_routes.csv` | **Credit card = 78.46%** (`3.50×` avg installments); `boleto` = **17.96%**. Cross-state routes (**63.82%** of items) cost **R$ 23.63/item (+75.7%)** vs. **R$ 13.45** same-state. |

---

## Project Architecture & Repository Layout

```text
OlistSQLproject/
├── SQL Scripts/
│   ├── 01_Raw_Schema.sql                # Database setup & raw staging table definitions (raw.*)
│   ├── 02_Bulk_Insert.sql               # BULK INSERT load of all 9 Kaggle CSV files into raw.*
│   ├── 03_data_profiling.sql            # Nulls, duplicates, data quality & anomaly checks
│   ├── 04_data_cleaning.sql             # Typed & cleaned relational tables (clean.*) with PK/FK keys
│   ├── 05_creating_views.sql            # Analytical views (gold.v_order_summary & gold.v_order_items)
│   ├── 06_views_data_check.sql          # Cross-layer row count, GMV & view parity checks
│   └── 07_business_analysis.sql         # Read-only Q1–Q7 executive queries (11 result grids)
├── Exports/
│   ├── q1_monthly_gmv.csv               # Monthly GMV, orders, AOV, running total & MoM growth
│   ├── q2a_order_status_funnel.csv      # Order count & share across 8 lifecycle statuses
│   ├── q2b_delivery_lead_times.csv      # Avg approval, seller prep, transit & total days
│   ├── q3_delay_vs_review.csv           # Delivery SLA buckets vs. avg stars & 1–2★ rate
│   ├── q4a_retention_kpis.csv           # Unique buyers, repeat rate, recency & avg LTV
│   ├── q4b_customer_segments.csv        # 4 buyer tiers: share of buyers, revenue & LTV
│   ├── q5a_top_categories.csv           # Top 10 English categories: rev, share & freight %
│   ├── q5b_top_products_per_cat.csv     # Top 3 hero SKUs inside each top 5 category
│   ├── q6_seller_pareto.csv             # Top 10% & Top 20% seller revenue concentration
│   ├── q7a_payment_mix.csv              # Delivered payment mix (split payments preserved)
│   └── q7b_shipping_routes.csv          # Same-State vs. Cross-State freight burden
├── Assets/
│   ├── olist_erd.png                    # Clean schema ERD (SSMS Database Diagram)
│   └── dashboard_preview.png            # 1-page executive dashboard preview
├── Raw Data/                            # Excluded via .gitignore (original Kaggle source CSVs)
├── build_dashboard.py                   # Python script (pandas/matplotlib) generating dashboard_preview.png
├── LEARNING_LOG.md                      # Engineering bugs caught, fixes & SQL notes
├── .gitignore
└── README.md
```

### Tech Stack
* **Database Engine:** Microsoft SQL Server 2025 (`17.0`) / SQL Server Management Studio (SSMS)
* **Query Language:** T-SQL (`CTE`, `SUM() OVER`, `LAG`, `DENSE_RANK`, `ROW_NUMBER`, `CEILING`, `CROSS JOIN`, `CASE`, `NULLIF`, explicit `DECIMAL` casting)
* **Visualization & QA:** Python (`pandas`, `numpy`, `matplotlib`)
* **Version Control:** Git & GitHub (managed in VS Code)

---

## Entity-Relationship Diagram (`clean` Schema)

![Olist Clean Schema ERD](Assets/olist_erd.png)

**Key Schema Notes (`04_data_cleaning.sql`):**
* **Hub-and-spoke order model:** `clean.orders` connects to `clean.customers` (`customer_id`), `clean.order_items` (`order_id`), `clean.order_payments` (`order_id`), and `clean.order_reviews` (`order_id`). `clean.order_items` links out to `clean.products` (`product_id`) and `clean.sellers` (`seller_id`).
* **Surrogate key on reviews:** `clean.order_reviews` uses **`review_sk`** as its primary key because Olist's `review_id` alone is not unique across orders.
* **Standalone reference tables:**
  * **`clean.geolocation`** (PK: `zip_code_prefix`, aggregated to 1 row per prefix with `avg_lat` / `avg_lng`, reduced from 1,000,163 raw rows to 19,015 unique prefixes) is intentionally left **without** a strict foreign key constraint because **278 zip code prefixes** in customer/seller records are missing from the geolocation reference table—a hard FK would have silently rejected valid orders.
  * **`clean.category_translation`** (PK: `product_category_name`) stays standalone because English category labels (`category_name_en`) are already mapped directly onto `clean.products` during cleaning for simpler downstream joins.

---

## Metric Definitions

* **GMV (`order_gmv`):** Total line-item checkout value defined as `price + freight_value`, before commissions, refunds, or unit costs (Olist does not publish `unit_cost`).
* **Product Revenue:** Sum of `price` excluding shipping (`freight_value`).
* **`total_paid` vs. `order_gmv`:** `total_paid` reads from `clean.order_payments` (preserving split payments such as voucher + credit card), whereas `order_gmv` sums sold line items. On delivered orders they reconcile within **R$ 2,688.02** (**0.017%**).
* **True Buyer Key (`customer_unique_id`):** Repeat rate and LTV aggregate by `customer_unique_id` (the actual buyer), *not* `customer_id` (which Olist regenerates on every order).
* **Weighted Freight %:** Calculated as `SUM(freight_value) / SUM(price)` rather than averaging item-level ratios, preventing low-priced items with high shipping fees from distorting category and route averages.
* **Recency Anchoring:** `recency_days` is anchored to `MAX(order_date)` inside the dataset via `CROSS JOIN` rather than `GETDATE()`, so historical 2016–2018 buyers aren't artificially aged by years.

---

## Data Quality, Validation & Known Limitations

Validated via `06_views_data_check.sql` and cross-checked across Q1, Q2a, Q4, Q7a, and Q7b:

| QA Check / Limitation | Verified Value | Analytical Handling |
| :--- | ---: | :--- |
| Total Orders (All Statuses) | **99,441** | Exact match across `clean.orders`, `gold.v_order_summary`, and Q2a |
| Total Product Value (All Statuses) | **R$ 13,591,643.70** | `0.00` variance across layers |
| Total Freight Value (All Statuses) | **R$ 2,251,909.54** | `0.00` variance across layers |
| Total GMV (All Statuses) | **R$ 15,843,553.24** | `R$ 423,779.49` above delivered-only GMV (2,963 non-delivered orders excluded) |
| Delivered GMV Cross-Check (Q1 = Q7b) | **R$ 15,419,773.75** | **R$ 0.00 diff** on both product (`R$ 13,221,498.11`) and freight (`R$ 2,198,275.64`) across 110,197 delivered items |
| Delivered Paid vs. GMV (Q7a vs. Q1) | **+R$ 2,688.02** | **0.017%** residual (rounding/adjustments across 100,756 payment rows, incl. 4,278 split-payment rows) |
| Itemless / Unfulfilled Payments | **R$ 161,676.89** | `unavailable` (603) + `canceled` (161) orders; part of broader **R$ 165,318.88** all-status payment gap |
| Missing Geolocation Zip Codes | **278** | Preserved orders by leaving `clean.geolocation` without a strict FK |
| Inverted Carrier Timestamps | **1,350** | `delivered_carrier_at < approved_at`; excluded from Q2b lead times (1,396 total excluded incl. 46 missing/negative-transit rows) |
| Unreviewed / Null-Delay Delivered Orders | **654** | `96,478 − 95,824`; excluded from Q3 SLA scoring so missing reviews don't skew averages |
| Sparse Early Ramp Months | **Sep–Dec 2016** | Only 267 delivered orders across Sep/Oct/Dec 2016; **`2016-11` has 0 rows** — trend charts begin at **`2017-01-01`** |
| Repeat-Rate Right Censoring | **~20 active months** | Buyers acquired in mid-2018 have short observation windows, slightly depressing measured repeat rate |

---

## Detailed Business Findings (`07_business_analysis.sql`)

### Q1. Monthly Growth & Seasonality (`Exports/q1_monthly_gmv.csv`)
* **Cumulative Delivered GMV (Sep 2016 – Aug 2018):** **R$ 15,419,773.75** (**85.74%** product / **14.26%** freight) across **96,478** delivered orders.
* **Rapid YoY Expansion:** Comparing Jan–Aug **2017** (21,998 orders, **R$ 3,472,898.25** GMV) vs. Jan–Aug **2018** (52,783 orders, **R$ 8,451,584.77** GMV) shows **+139.9% order growth** and **+143.4% GMV growth**.
* **Black Friday Peak:** **November 2017** hit an all-time high of **7,289 delivered orders** and **R$ 1,153,364.20 GMV** (**+53.55%** MoM), followed by a post-peak **-26.90%** dip in December 2017 (5,513 orders, **R$ 843,078.29**).
* **2018 Plateau (Jan–Aug):** Monthly volume stabilized between **6,099 and 7,069 orders/month** (avg **6,598**), generating **R$ 966,168.41 – R$ 1,132,878.93 GMV** (avg **R$ 1.06M/month**) with steady AOV (**R$ 147.39 – R$ 167.25**).
* **Edge-Month Caveat:** `2016-09` (1 order), `2016-10` (265 orders), missing `2016-11`, and `2016-12` (1 order) trigger extreme MoM percentages (`+32,306.71%`, `-99.96%`, `+649,657.24%`), and `LAG()` compares `2016-12` against `2016-10` rather than `2016-11`. Always chart trends starting **`2017-01-01`**.

<details>
<summary><strong>View Full Q1 Monthly Table (23 active months)</strong></summary>

| Order Month | Delivered Orders | Product Revenue (R$) | Freight Revenue (R$) | Total GMV (R$) | AOV (R$) | Running GMV (R$) | MoM Growth % |
| :--- | ---: | ---: | ---: | ---: | ---: | ---: | ---: |
| 2016-09-01 | 1 | 134.97 | 8.49 | 143.46 | 143.46 | 143.46 | — |
| 2016-10-01 | 265 | 40,325.11 | 6,165.55 | 46,490.66 | 175.44 | 46,634.12 | +32,306.71%* |
| 2016-12-01 | 1 | 10.90 | 8.72 | 19.62 | 19.62 | 46,653.74 | -99.96%* |
| 2017-01-01 | 750 | 111,798.36 | 15,684.01 | 127,482.37 | 169.98 | 174,136.11 | +649,657.24%* |
| 2017-02-01 | 1,653 | 234,223.40 | 37,015.92 | 271,239.32 | 164.09 | 445,375.43 | +112.77% |
| 2017-03-01 | 2,546 | 359,198.85 | 55,132.10 | 414,330.95 | 162.74 | 859,706.38 | +52.75% |
| 2017-04-01 | 2,303 | 340,669.68 | 50,142.72 | 390,812.40 | 169.70 | 1,250,518.78 | -5.68% |
| 2017-05-01 | 3,546 | 489,338.25 | 77,513.15 | 566,851.40 | 159.86 | 1,817,370.18 | +45.04% |
| 2017-06-01 | 3,135 | 421,923.37 | 68,127.00 | 490,050.37 | 156.32 | 2,307,420.55 | -13.55% |
| 2017-07-01 | 3,872 | 481,604.52 | 84,694.56 | 566,299.08 | 146.25 | 2,873,719.63 | +15.56% |
| 2017-08-01 | 4,193 | 554,699.70 | 91,132.66 | 645,832.36 | 154.03 | 3,519,551.99 | +14.04% |
| 2017-09-01 | 4,150 | 607,399.67 | 93,677.82 | 701,077.49 | 168.93 | 4,220,629.48 | +8.55% |
| 2017-10-01 | 4,478 | 648,247.65 | 102,869.36 | 751,117.01 | 167.73 | 4,971,746.49 | +7.14% |
| **2017-11-01** | **7,289** | **987,765.37** | **165,598.83** | **1,153,364.20** | **158.23** | **6,125,110.69** | **+53.55%** |
| 2017-12-01 | 5,513 | 726,033.19 | 117,045.10 | 843,078.29 | 152.93 | 6,968,188.98 | -26.90% |
| 2018-01-01 | 7,069 | 924,645.00 | 153,242.46 | 1,077,887.46 | 152.48 | 8,046,076.44 | +27.85% |
| 2018-02-01 | 6,555 | 826,437.13 | 139,731.28 | 966,168.41 | 147.39 | 9,012,244.85 | -10.36% |
| 2018-03-01 | 7,003 | 953,356.25 | 167,241.99 | 1,120,598.24 | 160.02 | 10,132,843.09 | +15.98% |
| 2018-04-01 | 6,798 | 973,534.09 | 159,344.84 | 1,132,878.93 | 166.65 | 11,265,722.02 | +1.10% |
| 2018-05-01 | 6,749 | 977,544.69 | 151,229.83 | 1,128,774.52 | 167.25 | 12,394,496.54 | -0.36% |
| 2018-06-01 | 6,099 | 856,077.86 | 155,900.43 | 1,011,978.29 | 165.93 | 13,406,474.83 | -10.35% |
| 2018-07-01 | 6,159 | 867,953.46 | 159,853.82 | 1,027,807.28 | 166.88 | 14,434,282.11 | +1.56% |
| 2018-08-01 | 6,351 | 838,576.64 | 146,915.00 | 985,491.64 | 155.17 | 15,419,773.75 | -4.12% |

*\*Sparse edge-month distortion; `2016-11` has zero delivered rows.*
</details>

---

### Q2. Fulfillment Funnel & Delivery Lead Times (`q2a_order_status_funnel.csv`, `q2b_delivery_lead_times.csv`)

| Order Status | Orders | Share % |
| :--- | ---: | ---: |
| `delivered` | 96,478 | 97.02% |
| `shipped` | 1,107 | 1.11% |
| `canceled` | 625 | 0.63% |
| `unavailable` | 609 | 0.61% |
| `invoiced` | 314 | 0.32% |
| `processing` | 301 | 0.30% |
| `created` | 5 | 0.01% |
| `approved` | 2 | 0.00% |
| **Total** | **99,441** | **100.00%** |

**Stage-by-Stage Lead Times** (`95,082` valid delivered orders; 1,396 excluded incl. 1,350 inverted carrier timestamps):

| Valid Orders | Payment Approval | Seller Prep (`approved → carrier`) | Carrier Transit (`carrier → customer`) | End-to-End Total |
| ---: | ---: | ---: | ---: | ---: |
| **95,082** | **9.65 hrs** (~0.40 days) | **2.75 days** | **9.32 days** | **12.56 days** |

* **Carrier transit is the dominant bottleneck:** **77.2%** of post-approval fulfillment time (`9.32 / (2.75 + 9.32)`) is spent **in transit with carriers**, vs. only **22.8%** in seller preparation.
* Only **1.24%** of orders (`canceled` + `unavailable` = 1,234) failed outright, while **1.74%** (`1,729`) remained in-flight at snapshot cutoff.
* *SQL nuance:* Stage sum (`0.40 + 2.75 + 9.32 = 12.47 days`) sits `0.09 days` below `avg_total_days` (`12.56`) because `DATEDIFF(DAY, ...)` counts midnight boundary crossings rather than exact 24-hour spans.

---

### Q3. Delivery Delay vs. Review Score (`Exports/q3_delay_vs_review.csv`)

| SLA Bucket | Reviewed Orders | Share % | Avg Review (1–5★) | 1–2★ Bad Review Rate | Est. 1–2★ Reviews |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **1. On Time / Early** | 89,443 | 93.34% | **4.29★** | **9.23%** | ~8,256 |
| **2. 1–3 Days Late** | 1,852 | 1.93% | **3.29★** | **32.18%** | ~596 |
| **3. 4–7 Days Late** | 1,748 | 1.82% | **2.11★** | **67.56%** | ~1,181 |
| **4. 8+ Days Late** | 2,781 | 2.90% | **1.70★** | **79.18%** | ~2,202 |
| **Total / Weighted** | **95,824** | **100.00%** | **4.16★** | **12.77%** | **~12,234** |

* **Disproportionate reputation damage:** Late orders represent just **6.66%** of reviewed orders (`6,381`), yet generate **~32.5% of all 1–2★ reviews** (~3,979 of ~12,234).
* **The Day-4 Cliff:** Average rating plunges **-1.00★** in just 1–3 late days, then collapses to **2.11★** at 4–7 days late (**67.56%** negative). Orders **8+ days late** (`2.90%` of volume) average **1.70★** — a **-2.59★ drop** and **8.6× higher bad-review rate** than on-time deliveries.

---

### Q4. True Repeat Rate & Customer Segments (`q4a_retention_kpis.csv`, `q4b_customer_segments.csv`)

**Headline Retention KPIs** (grouped by `customer_unique_id`, recency anchored to dataset max date):

| Unique Buyers | Repeat Buyers (2+ Orders) | True Repeat Rate | Avg Recency | Avg LTV |
| ---: | ---: | ---: | ---: | ---: |
| **93,358** | **2,801** | **3.00%** | **237.48 days** | **R$ 165.17** |

| Customer Segment | Buyers | Share of Buyers | Share of Revenue | Avg LTV (R$) | Est. Total Spend (R$) |
| :--- | ---: | ---: | ---: | ---: | ---: |
| **1. One-Time (< R$150)** | 61,082 | 65.43% | 31.27% | R$ 78.93 | ~R$ 4,821,202 |
| **2. One-Time (R$150+)** | 29,475 | 31.57% | **63.13%** | **R$ 330.25** | ~R$ 9,734,119 |
| **3. Repeat (2 Orders)** | 2,573 | 2.76% | 4.86% | R$ 291.03 | ~R$ 748,820 |
| **4. Loyal (3+ Orders)** | 228 | 0.24% | 0.75% | **R$ 506.03** | ~R$ 115,375 |

* **Acquisition-driven marketplace:** Only **3.00%** of unique buyers return (`1.033` delivered orders per buyer); Repeat + Loyal tiers combined generate just **5.61%** of total revenue.
* **Highest-leverage target segment:** **`One-Time (R$150+)`** buyers (**29,475** customers) contribute **63.13%** of revenue with an avg LTV (**R$ 330.25**) **higher than 2-order repeat buyers (`R$ 291.03`)**. Winning back even **5%** of them for one average order (`R$ 159.83`) represents **~R$ 235,545** in incremental GMV.
* **Loyal power buyers:** The **228** customers with 3+ orders spend **R$ 506.03** on average — **6.4×** the LTV of `< R$150` one-time buyers.

---

### Q5. Top Categories & Hero Products (`q5a_top_categories.csv`, `q5b_top_products_per_cat.csv`)

The **top 10 categories** generate **R$ 8,254,334.23** — **62.43%** of all delivered product revenue (`R$ 13,221,498.11`):

| Rank | Category (English) | Delivered Orders | Units Sold | Product Revenue (R$) | Rev Share % | Avg Unit Price (R$) | Weighted Freight % |
| :---: | :--- | ---: | ---: | ---: | ---: | ---: | ---: |
| 1 | `health_beauty` | 8,647 | 9,465 | 1,233,131.72 | 9.33% | 130.28 | 14.51% |
| 2 | `watches_gifts` | 5,495 | 5,859 | 1,166,176.98 | 8.82% | **199.04** | **8.42%** |
| 3 | `bed_bath_table` | **9,272** | **10,953** | 1,023,434.76 | 7.74% | 93.44 | 19.72% |
| 4 | `sports_leisure` | 7,530 | 8,431 | 954,852.55 | 7.22% | 113.25 | 17.11% |
| 5 | `computers_accessories` | 6,530 | 7,644 | 888,724.61 | 6.72% | 116.26 | 16.20% |
| 6 | `furniture_decor` | 6,307 | 8,160 | 711,927.69 | 5.38% | 87.25 | **23.65%** |
| 7 | `housewares` | 5,743 | 6,795 | 615,628.69 | 4.66% | 90.60 | **23.19%** |
| 8 | `cool_stuff` | 3,559 | 3,718 | 610,204.10 | 4.62% | 164.12 | 13.35% |
| 9 | `auto` | 3,810 | 4,140 | 578,966.65 | 4.38% | 139.85 | 15.63% |
| 10 | `toys` | 3,804 | 4,030 | 471,286.48 | 3.56% | 116.94 | 16.08% |

* **Volume vs. ticket trade-off:** `bed_bath_table` drives the most orders (`9,272`) and units (`10,953`), but `health_beauty` leads revenue (**R$ 1.23M**). `watches_gifts` offers the cleanest unit economics (**R$ 199.04** avg price, **8.42%** freight — nearly **3× lighter** than bulky **`furniture_decor` at 23.65%** and **`housewares` at 23.19%**).
* **Fragmented SKU tail (`q5b_top_products_per_cat.csv`):** Even the top 3 SKUs combined account for only **2.72% (`sports_leisure`) to 11.44% (`computers_accessories`)** of their category's