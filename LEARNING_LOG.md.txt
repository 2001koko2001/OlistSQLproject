# Olist SQL Project — Learning Log

Engineering bugs caught, fixes applied, analytical traps avoided, and SQL concepts verified during `OlistSQLproject`.

---

## Bugs, Data Quality Issues & Fixes

| Issue Encountered | Root Cause | Fix Applied |
| :--- | :--- | :--- |
| Trailing newline artifacts in raw imports | Windows carriage returns (`CHAR(13)`) embedded in CSV text fields | Stripped `CHAR(13)` during transformation in `04_data_cleaning.sql` |
| Missing dates defaulting to `1900-01-01` | Empty strings (`''`) cast to `DATETIME` convert to `1900-01-01` in SQL Server | Wrapped raw strings with `NULLIF(LTRIM(RTRIM(...)), '')` prior to type casting |
| Slow profiling queries | Staging columns defaulted to `NVARCHAR(MAX)` | Moved to appropriately sized data types in `clean.*` |
| `Msg 8622` query-hint failure | `OPTION (HASH JOIN)` forced plan failure inside `03_data_profiling.sql` | Removed forced join hint so SQL Server's optimizer selects a valid plan |
| Unusually low average prep times | **1,350** orders had `delivered_carrier_at < approved_at` (inverted timestamps) | Excluded negative prep/transit rows in Q2b (1,396 excluded total, 95,082 valid) and documented the limitation |
| `LAG()` comparing `2016-12` to `2016-10` | `LAG()` looks at the previous *row*, not previous *calendar month*; `2016-11` had 0 delivered orders | Flagged sparse late-2016 rows and started trend charts at `2017-01-01` |
| Missing column headers in saved CSVs | SSMS disables saving grid headers by default (and option changes apply only to *new* tabs) | Enabled *Include column headers when saving the results grid* in Settings and verified headers across all 11 CSVs |
| Misnamed `q7b_payment_mix.csv` | Grid 11 (`Same State` vs. `Cross-State` shipping) was accidentally saved with Q7a's filename | Verified contents reconciled 100% with Q1 GMV and renamed to `q7b_shipping_routes.csv` |
| `KeyError: 'delivered_orders'` in Python | `q1_monthly_gmv.csv` used `Delivered_orders` and `Average_order_Value` instead of lowercase aliases | Renamed both columns in memory inside `build_dashboard.py` without altering the SQL export |
| `R$` rendered as math italics in matplotlib | matplotlib interprets pairs of `$` symbols as LaTeX math mode | Added `plt.rcParams["text.parse_math"] = False` in `build_dashboard.py` |
| Lost secondary payment methods | `gold.v_order_summary` keeps only the primary payment method per order | Queried `clean.order_payments` directly in Q7a — preserved **4,278** extra split-payment rows |
| Integer truncation in averages/ratios | SQL Server drops decimals on `INT` division and `AVG(INT)` | Used `100.0 *` and `CAST(... AS DECIMAL(10,2))` before `AVG()`, plus `NULLIF(..., 0)` |

---

## Analytical Traps Caught (Interview Talking Points)

1. **Why Q2b stage averages don't add up exactly to `avg_total_days`:**
   `9.65 hrs` (`0.40 days`) + `2.75 days` + `9.32 days` = `12.47 days` vs. `avg_total_days = 12.56 days` (`0.09 day` gap) because SQL Server's `DATEDIFF(DAY, start, end)` counts midnight crossings rather than exact 24-hour fractional durations.
2. **Why `customer_unique_id` matters:**
   Grouping by `customer_id` yields `0%` repeat buyers because Olist assigns a new `customer_id` to every order. Grouping by `customer_unique_id` reveals the true **3.00%** repeat rate (`2,801 / 93,358`).
3. **Why `One-Time (R$150+)` beats `Repeat (2 Orders)` on LTV:**
   A single high-ticket purchase (`avg R$ 330.25`) outweighs two low-ticket repeat orders (`avg R$ 291.03`), proving segmentation must combine **frequency AND spend**, not frequency alone.
4. **Why `MAX(order_date)` beats `GETDATE()` for recency:**
   Using `GETDATE()` in 2026 would show every 2016–2018 customer as ~8+ years inactive. Anchoring via `CROSS JOIN` to the dataset's max date gives a realistic `237.48 day` avg recency.
5. **Why `weighted_freight_pct` beats `AVG(freight_value / price)`:**
   Cheap R$10 items with R$18 shipping (`180%`) skew unweighted averages wildly upward; `SUM(freight_value) / SUM(price)` accurately measures true shipping share (`18.29%` cross-state vs. `12.97%` same-state).
6. **Why `total_paid` differs slightly from `order_gmv`:**
   All-status gap is **R$ 165,318.88** (dominated by **R$ 161,676.89** in itemless `unavailable` [603] and `canceled` [161] orders). Filtering Q7a to `delivered` collapses the residual difference to just **R$ 2,688.02** (**0.017%**).
7. **Right-censoring bias in retention:**
   Mid-2018 cohorts had only weeks/months before the dataset cutoff to place a second order, slightly depressing measured repeat rate.

---

## Concepts Checklist
- [x] Medallion-style separation (`raw` → `clean` → `gold` views)
- [x] Cross-layer QA parity (`06_views_data_check.sql` — `R$ 0.00` diff on 99,441 orders and R$ 15,843,553.24 GMV)
- [x] Cross-export parity (`Q1` = `Q2a` delivered count `96,478`; `Q1` = `Q7b` exact GMV `R$ 15,419,773.75`)
- [x] Window functions (`SUM() OVER`, `LAG()`, `DENSE_RANK()`, `ROW_NUMBER()`)
- [x] True buyer deduplication (`customer_unique_id` vs. `customer_id`)
- [x] Dynamic recency anchoring (`MAX(order_date)` via `CROSS JOIN`)
- [x] Weighted vs. unweighted ratios (`SUM(freight_value) / SUM(price)`)
- [x] Dynamic Pareto cutoffs (`CEILING(total_sellers * 0.10 / 0.20)`)
- [x] Reproducible Python dashboard script (`build_dashboard.py` → `Assets/dashboard_preview.png`)
- [x] Complete Q1–Q7 metrics & quantified recommendations populated in `README.md`
- [ ] Save `Assets/olist_erd.png` from SSMS Database Diagrams
- [ ] Push verified repository to GitHub & inspect rendered page