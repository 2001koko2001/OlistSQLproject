# Olist Brazilian E-Commerce — SQL Server Analysis

This project analyzes nearly 100,000 real Brazilian e-commerce orders from the [Kaggle Olist dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (September 2016 – August 2018) using **Microsoft SQL Server 2025 (17.0 / SSMS)**.

It walks through the full analytics workflow — loading raw CSVs, cleaning and modeling 9 relational tables, building reusable reporting views, checking every total for zero-cent accuracy, answering 7 business questions, and generating a visual dashboard with Python.

![Olist Executive Dashboard](Assets/dashboard_preview.png)

## The Story at a Glance

The platform processed **R$ 15.84M** in total orders (**99,441** orders), with **96,478 delivered orders** generating **R$ 15.42M**. Sales grew quickly (+143.4% YoY in Jan–Aug 2018 vs. 2017), **yet three clear bottlenecks hold the business back:** almost nobody buys twice, late deliveries tank review scores, and shipping across state lines costs far more.

| Metric | Result | Why It Matters |
| :--- | ---: | :--- |
| **Delivered Orders** | **96,478** | **97.02%** of all 99,441 orders completed delivery |
| **Delivered Sales (GMV)** | **R$ 15.42M** | R$ 13.22M products + R$ 2.20M shipping (exact: R$ 15,419,773.75) |
| **Average Order Value (AOV)** | **R$ 159.83** | 2018 monthly average stayed steady (R$ 147.39 – R$ 167.25) |
| **True Repeat Buyer Rate** | **3.00%** | Only **2,801 of 93,358** unique buyers purchased more than once |
| **Average Review Score** | **4.16 ★** | Across **95,824** reviewed delivered orders |
| **On-Time Delivery Rate** | **93.34%** | Just **6.66%** late orders cause **~32.5%** of all 1–2★ reviews |
| **Cross-State Freight Share** | **63.82%** of items | **R$ 23.63**/item (+75.7% vs. **R$ 13.45** same-state) |
| **Seller Concentration** | **82.29%** from Top 20% | **594 sellers** drive more than 4/5 of product revenue |

## 7 Business Questions Answered

All analysis queries live in `SQL Codes/07_business_analysis.sql`, and each output is saved in `Exports/`.

| # | Question (Plain English) | Key Finding | Output File(s) |
| :---: | :--- | :--- | :--- |
| **Q1** | **How are sales growing over time?** | **R$ 15.42M** delivered GMV, **+143.4% YoY** (Jan–Aug 2018 vs. 2017). Peak month was **Nov 2017** (Black Friday: **R$ 1.15M**, 7,289 orders). | `q1_monthly_gmv.csv` |
| **Q2** | **Where does delivery time actually go?** | **97.02%** of orders are delivered. **Carrier transit (9.32 days)** takes **77.2%** of post-approval fulfillment time — vs. **2.75 days** seller prep and **9.65 hrs** approval. | `q2a_order_status_funnel.csv`, `q2b_delivery_lead_times.csv` |
| **Q3** | **How much do late deliveries hurt reviews?** | On-time orders average **4.29 ★** (**9.23%** 1–2★). Late orders (**6.66%**) generate **~32.5%** of all bad reviews, dropping to **2.11 ★** (4–7 days late) and **1.70 ★** (8+ days late — **8.6× worse**). | `q3_delay_vs_review.csv` |
| **Q4** | **Do customers come back — and who spends most?** | Only **3.00%** repeat (`2,801 / 93,358` unique shoppers). **`One-Time (R$150+)`** buyers drive **63.13%** of revenue (**R$ 330.25** avg LTV) — higher than 2-order repeat buyers (**R$ 291.03**). | `q4a_retention_kpis.csv`, `q4b_customer_segments.csv` |
| **Q5** | **Which categories bring in the most revenue?** | Top product categories — led by `health_beauty` (**R$ 1.23M**) and `watches_gifts` — generate **over 62%** of delivered product revenue. | `q5a_top_categories.csv`, `q5b_top_products_per_cat.csv` |
| **Q6** | **How reliant is Olist on its top sellers?** | Steep Pareto concentration: the **top 20% of sellers (594 merchants)** produce **82.29%** of delivered product revenue. | `q6_seller_pareto.csv` |
| **Q7** | **How do buyers pay, and what drives freight costs?** | Credit cards dominate at **78.46%** of payments. **63.82%** of items ship across state borders at **R$ 23.63/item** (**+75.7%** more than **R$ 13.45** same-state). | `q7a_payment_mix.csv`, `q7b_shipping_routes.csv` |

## Recommendations

- **Intervene before orders arrive late:** Flag shipments trending past their promised date and notify buyers early — cutting the worst delays (4–8+ days late) targets roughly **one-third of all 1–2★ reviews**.
- **Win back high-value one-time buyers:** Since repeat purchasing sits at **3.00%**, run targeted follow-up offers for `One-Time (R$150+)` shoppers rather than discounting broadly.
- **Optimize interstate shipping & retain key sellers:** Focus carrier negotiations and routing on the cross-state lanes driving **63.82%** of volume and **+75.7%** higher freight, while protecting relationships with the **594 top sellers** generating **82.29%** of product sales.

## How the SQL Pipeline Works

The data moves through **3 schemas** inside SQL Server so raw data is never altered and every chart reads from verified logic:

1. **`raw` (Staging):** Loads all 9 original Kaggle CSV files untouched.
2. **`clean` (Relational Model):** Fixes data types, removes duplicates, handles anomalies (such as inverted timestamps), and enforces primary and foreign keys across **9 relational tables**.
3. **`gold` (Reporting Views):** Provides **2 analytics-ready views** designed at separate grains so queries stay simple and never double-count totals:
   - `gold.v_order_summary` — **1 row per order** (used for GMV, delivery times, late rate, retention).
   - `gold.v_order_items` — **1 row per product line item** (used for categories, top products, seller concentration).

![Olist Entity Relationship Diagram](Assets/olist_erd.png)

### 3 Rules That Keep the Numbers Honest

- **Delivered orders only for KPIs:** Canceled, unavailable, or unfinished orders are excluded from sales, delivery, and retention metrics (while still visible in the Q2 order funnel).
- **Track real people, not order IDs:** Olist assigns a brand-new `customer_id` to every order. Retention metrics group by **`customer_unique_id`** — otherwise repeat purchasing falsely looks like 0%.
- **Cross-layer reconciliation (`R$ 0.00` variance):** `06_views_data_check.sql` verifies that row counts and revenue match across `raw`, `clean`, and `gold` (**99,441** orders, **R$ 15,843,553.24** total GMV) with zero drift.

## Quick Glossary (Plain English)

| Term | Meaning |
| :--- | :--- |
| **GMV** | *Gross Merchandise Value* — total value of goods + shipping sold on the marketplace (**not** Olist's profit). Currency is **R$** (Brazilian Real). |
| **AOV / LTV** | *Average Order Value* (sales per order) and *Lifetime Value* (total sales per unique buyer). |
| **Grain** | What **one single row** represents in a table or view (e.g., 1 order vs. 1 item). Mixing grains without summarizing first causes double-counting ("fan-out"). |
| **PK / FK & ERD** | *Primary Key* (unique row ID), *Foreign Key* (link to another table), and *Entity Relationship Diagram* (the visual map in `olist_erd.png`). |
| **Pareto (80/20)** | Testing whether a small share of sellers drives most revenue (here, **20% → 82.29%**). |
| **QA Parity (`R$ 0.00`)** | Confirmation that SQL totals and exported dashboard totals match down to the exact cent. |

## What's Inside

```text
OlistSQLproject/
├── SQL Codes/
│   ├── 01_Raw_Schema.sql            # Creates database, schemas, and raw tables
│   ├── 02_Bulk_Insert.sql           # Loads the 9 Olist CSVs into raw tables
│   ├── 03_data_profiling.sql        # Row counts, nulls, keys, and anomaly checks
│   ├── 04_data_cleaning.sql         # Builds 9 clean tables with PK/FK constraints
│   ├── 05_creating_views.sql        # Builds gold.v_order_summary & gold.v_order_items
│   ├── 06_views_data_check.sql      # Cross-layer reconciliation (R$ 0.00 variance)
│   └── 07_business_analysis.sql     # Answers business questions Q1–Q7
├── Exports/
│   ├── q1_monthly_gmv.csv
│   ├── q2a_order_status_funnel.csv
│   ├── q2b_delivery_lead_times.csv
│   ├── q3_delay_vs_review.csv
│   ├── q4a_retention_kpis.csv
│   ├── q4b_customer_segments.csv
│   ├── q5a_top_categories.csv
│   ├── q5b_top_products_per_cat.csv
│   ├── q6_seller_pareto.csv
│   ├── q7a_payment_mix.csv
│   └── q7b_shipping_routes.csv
├── Assets/
│   ├── dashboard_preview.png        # Executive dashboard generated by Python
│   └── olist_erd.png                # Relational database diagram from SSMS
├── build_dashboard.py               # Builds dashboard_preview.png from Exports/
├── LEARNING_LOG.md                  # Notes, bugs solved, and lessons learned
├── README.md
├── .gitignore                       # Keeps local Raw Data/ & temp files off GitHub
└── .gitattributes                   # Consistent line endings across platforms
```

## How to Run It Yourself

1. Download the [Olist dataset from Kaggle](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) and save all 9 CSV files into a local `Raw Data/` folder (kept off GitHub via `.gitignore`).
2. Open `SQL Codes/02_Bulk_Insert.sql` and update the folder path if your `Raw Data/` folder is not in `C:\SQL Project\Raw Data`.
3. In SSMS, run scripts `01` through `07` in numerical order.
4. *(Optional)* Run `pip install pandas numpy matplotlib` and then `python build_dashboard.py` to regenerate `Assets/dashboard_preview.png` from `Exports/`.

## Tech Stack & Limitations

- **Tools:** Microsoft SQL Server 2025 (17.0), T-SQL, SSMS, Python (`pandas`, `numpy`, `matplotlib`)
- **Dataset Scope:** September 2016 – August 2018 (anonymized public marketplace snapshot)
- **Known Limitations:** No product cost, seller fee, or marketing spend data — so financial figures measure **sales volume (GMV)**, not profit or customer acquisition cost.
