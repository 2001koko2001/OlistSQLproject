/* ============================================================================
   07_business_analysis.sql — OlistSQLproject (Read-Only Executive Queries)
   Source views: gold.v_order_summary, gold.v_order_items
   Exception:    Q7a reads clean.order_payments directly to preserve split payments
   Outputs (11 CSV grids in Exports/):
     Q1  - q1_monthly_gmv.csv          Monthly GMV, orders, AOV, running total & MoM %
     Q2a - q2a_order_status_funnel.csv Order count & share across 8 lifecycle statuses
     Q2b - q2b_delivery_lead_times.csv Avg approval, seller prep, transit & total days
     Q3  - q3_delay_vs_review.csv      Delivery SLA buckets vs. avg stars & 1-2 star %
     Q4a - q4a_retention_kpis.csv      Unique buyers, repeat rate, recency & avg LTV
     Q4b - q4b_customer_segments.csv   Buyer tiers: customer share, revenue share & LTV
     Q5a - q5a_top_categories.csv      Top 10 categories: revenue, share & freight %
     Q5b - q5b_top_products_per_cat.csv Top 3 hero SKUs per top 5 category
     Q6  - q6_seller_pareto.csv        Top 10% & Top 20% seller revenue concentration
     Q7a - q7a_payment_mix.csv         Delivered payment mix (incl. split payments)
     Q7b - q7b_shipping_routes.csv     Same-State vs. Cross-State freight burden
   ============================================================================ */
-- ============================================================================

USE OlistSQLproject;
GO

-- ============================================================================
-- Q1: Monthly Growth & Seasonality (Delivered Orders)
-- Export: Exports/q1_monthly_gmv.csv
-- ============================================================================
WITH monthly AS (
    SELECT
        order_month,
        COUNT(DISTINCT order_id) AS delivered_orders,
        CAST(SUM(order_gmv) AS DECIMAL(18, 2)) AS monthly_gmv,
        CAST(SUM(order_gmv) / NULLIF(COUNT(DISTINCT order_id), 0) AS DECIMAL(10, 2)) AS aov
    FROM gold.v_order_summary
    WHERE order_status = 'delivered'
    GROUP BY order_month
)
SELECT
    order_month,
    delivered_orders,
    monthly_gmv,
    aov,
    LAG(monthly_gmv) OVER (ORDER BY order_month) AS prev_month_gmv,
    CAST(
        100.0 * (monthly_gmv - LAG(monthly_gmv) OVER (ORDER BY order_month))
        / NULLIF(LAG(monthly_gmv) OVER (ORDER BY order_month), 0)
        AS DECIMAL(10, 2)
    ) AS mom_gmv_pct
FROM monthly
ORDER BY order_month;
GO

-- ============================================================================
-- Q2a: Order Status Funnel (All Statuses)
-- Export: Exports/q2a_order_status_funnel.csv
-- ============================================================================
WITH total AS (
    SELECT COUNT(*) AS total_orders
    FROM clean.orders
)
SELECT
    o.order_status,
    COUNT(*) AS order_count,
    CAST(100.0 * COUNT(*) / NULLIF(t.total_orders, 0) AS DECIMAL(10, 2)) AS share_pct
FROM clean.orders AS o
CROSS JOIN total AS t
GROUP BY o.order_status, t.total_orders
ORDER BY order_count DESC;
GO

-- ============================================================================
-- Q2b: Delivery Lead Times (Delivered Orders)
-- Export: Exports/q2b_delivery_lead_times.csv
-- Note:   Excludes inverted/negative intervals from stage averages.
-- ============================================================================
SELECT
    COUNT(*) AS delivered_orders_total,
    CAST(
        AVG(CASE WHEN hours_to_approve >= 0 THEN CAST(hours_to_approve AS DECIMAL(10, 2)) END)
        AS DECIMAL(10, 2)
    ) AS avg_approval_hours,
    CAST(
        AVG(CASE WHEN days_approve_to_carrier >= 0 THEN CAST(days_approve_to_carrier AS DECIMAL(10, 2)) END)
        AS DECIMAL(10, 2)
    ) AS avg_seller_prep_days,
    CAST(
        AVG(CASE WHEN days_carrier_to_customer >= 0 THEN CAST(days_carrier_to_customer AS DECIMAL(10, 2)) END)
        AS DECIMAL(10, 2)
    ) AS avg_carrier_transit_days,
    CAST(
        AVG(CASE WHEN total_delivery_days >= 0 THEN CAST(total_delivery_days AS DECIMAL(10, 2)) END)
        AS DECIMAL(10, 2)
    ) AS avg_end_to_end_days,
    SUM(CASE WHEN delivered_carrier_at < approved_at THEN 1 ELSE 0 END) AS excluded_inverted_carrier_rows
FROM gold.v_order_summary
WHERE order_status = 'delivered';
GO

-- ============================================================================
-- Q3: Delivery Delay vs. Review Score
-- Export: Exports/q3_delay_vs_review.csv
-- ============================================================================
WITH order_delays AS (
    SELECT
        o.order_id,
        o.delivery_delay_days,
        r.review_score
    FROM gold.v_order_summary AS o
    INNER JOIN clean.order_reviews AS r
        ON o.order_id = r.order_id
    WHERE o.order_status = 'delivered'
      AND o.delivery_delay_days IS NOT NULL
),
bucketed AS (
    SELECT
        CASE
            WHEN delivery_delay_days <= 0 THEN 'On Time / Early'
            WHEN delivery_delay_days BETWEEN 1 AND 3 THEN '1-3 Days Late'
            WHEN delivery_delay_days BETWEEN 4 AND 7 THEN '4-7 Days Late'
            ELSE '8+ Days Late'
        END AS delay_bucket,
        CASE
            WHEN delivery_delay_days <= 0 THEN 1
            WHEN delivery_delay_days BETWEEN 1 AND 3 THEN 2
            WHEN delivery_delay_days BETWEEN 4 AND 7 THEN 3
            ELSE 4
        END AS sort_order,
        review_score
    FROM order_delays
)
SELECT
    delay_bucket,
    COUNT(*) AS review_count,
    CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(10, 2)) AS share_pct,
    CAST(AVG(CAST(review_score AS DECIMAL(10, 2))) AS DECIMAL(10, 2)) AS avg_review_score,
    CAST(
        100.0 * SUM(CASE WHEN review_score IN (1, 2) THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10, 2)
    ) AS pct_1_2_star
FROM bucketed
GROUP BY delay_bucket, sort_order
ORDER BY sort_order;
GO

-- ============================================================================
-- Q4a: True Repeat Rate & Customer Retention KPIs
-- Export: Exports/q4a_retention_kpis.csv
-- ============================================================================
WITH customer_orders AS (
    SELECT
        customer_unique_id,
        COUNT(DISTINCT order_id) AS order_count,
        SUM(order_gmv) AS total_gmv
    FROM gold.v_order_summary
    WHERE order_status = 'delivered'
    GROUP BY customer_unique_id
)
SELECT
    COUNT(*) AS unique_buyers,
    SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) AS repeat_buyers,
    CAST(
        100.0 * SUM(CASE WHEN order_count >= 2 THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0)
        AS DECIMAL(10, 2)
    ) AS true_repeat_rate_pct,
    CAST(AVG(CAST(total_gmv AS DECIMAL(18, 2))) AS DECIMAL(10, 2)) AS avg_buyer_ltv,
    CAST(AVG(CASE WHEN order_count >= 2 THEN CAST(total_gmv AS DECIMAL(18, 2)) END) AS DECIMAL(10, 2)) AS avg_repeat_ltv,
    CAST(AVG(CASE WHEN order_count = 1 THEN CAST(total_gmv AS DECIMAL(18, 2)) END) AS DECIMAL(10, 2)) AS avg_onetime_ltv
FROM customer_orders;
GO

-- ============================================================================
-- Q4b: Customer Segments (Value & Frequency)
-- Export: Exports/q4b_customer_segments.csv
-- ============================================================================
WITH max_dt AS (
    SELECT MAX(purchased_at) AS snapshot_date
    FROM gold.v_order_summary
    WHERE order_status = 'delivered'
),
customer_metrics AS (
    SELECT
        o.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS order_count,
        CAST(SUM(o.order_gmv) AS DECIMAL(18, 2)) AS lifetime_gmv,
        DATEDIFF(DAY, MAX(o.purchased_at), m.snapshot_date) AS recency_days
    FROM gold.v_order_summary AS o
    CROSS JOIN max_dt AS m
    WHERE o.order_status = 'delivered'
    GROUP BY o.customer_unique_id, m.snapshot_date
),
segmented AS (
    SELECT
        CASE
            WHEN order_count >= 3 THEN 'Loyal (3+ Orders)'
            WHEN order_count = 2 THEN 'Repeat (2 Orders)'
            WHEN lifetime_gmv >= 150 THEN 'One-Time R$150+'
            ELSE 'One-Time Under R$150'
        END AS customer_segment,
        lifetime_gmv,
        recency_days
    FROM customer_metrics
)
SELECT
    customer_segment,
    COUNT(*) AS buyer_count,
    CAST(100.0 * COUNT(*) / NULLIF(SUM(COUNT(*)) OVER (), 0) AS DECIMAL(10, 2)) AS buyer_share_pct,
    CAST(SUM(lifetime_gmv) AS DECIMAL(18, 2)) AS segment_gmv,
    CAST(100.0 * SUM(lifetime_gmv) / NULLIF(SUM(SUM(lifetime_gmv)) OVER (), 0) AS DECIMAL(10, 2)) AS gmv_share_pct,
    CAST(AVG(lifetime_gmv) AS DECIMAL(10, 2)) AS avg_ltv,
    CAST(AVG(CAST(recency_days AS DECIMAL(10, 2))) AS DECIMAL(10, 1)) AS avg_recency_days
FROM segmented
GROUP BY customer_segment
ORDER BY segment_gmv DESC;
GO

-- ============================================================================
-- Q5a: Top 10 Product Categories (Delivered Product Revenue)
-- Export: Exports/q5a_top_categories.csv
-- ============================================================================
SELECT TOP 10
    COALESCE(category_name_en, 'unknown') AS category,
    COUNT(DISTINCT order_id) AS delivered_orders,
    COUNT(*) AS units_sold,
    CAST(SUM(price) AS DECIMAL(18, 2)) AS product_revenue,
    CAST(SUM(freight_value) AS DECIMAL(18, 2)) AS total_freight,
    CAST(100.0 * SUM(freight_value) / NULLIF(SUM(price), 0) AS DECIMAL(10, 2)) AS freight_to_price_pct,
    CAST(SUM(price) / NULLIF(COUNT(*), 0) AS DECIMAL(10, 2)) AS avg_unit_price
FROM gold.v_order_items
WHERE order_status = 'delivered'
GROUP BY COALESCE(category_name_en, 'unknown')
ORDER BY product_revenue DESC;
GO

-- ============================================================================
-- Q5b: Top 3 Hero Products per Top 10 Category
-- Export: Exports/q5b_top_products_per_cat.csv
-- ============================================================================
WITH top_cats AS (
    SELECT TOP 10
        COALESCE(category_name_en, 'unknown') AS category
    FROM gold.v_order_items
    WHERE order_status = 'delivered'
    GROUP BY COALESCE(category_name_en, 'unknown')
    ORDER BY SUM(price) DESC
),
product_rev AS (
    SELECT
        COALESCE(i.category_name_en, 'unknown') AS category,
        i.product_id,
        COUNT(*) AS units_sold,
        CAST(SUM(i.price) AS DECIMAL(18, 2)) AS product_revenue,
        DENSE_RANK() OVER (
            PARTITION BY COALESCE(i.category_name_en, 'unknown')
            ORDER BY SUM(i.price) DESC
        ) AS rev_rank
    FROM gold.v_order_items AS i
    INNER JOIN top_cats AS tc
        ON COALESCE(i.category_name_en, 'unknown') = tc.category
    WHERE i.order_status = 'delivered'
    GROUP BY COALESCE(i.category_name_en, 'unknown'), i.product_id
)
SELECT
    category,
    rev_rank,
    product_id,
    units_sold,
    product_revenue
FROM product_rev
WHERE rev_rank <= 3
ORDER BY category, rev_rank;
GO

-- ============================================================================
-- Q6: Seller Pareto Concentration (Top 10% & Top 20% of Sellers)
-- Export: Exports/q6_seller_pareto.csv
-- ============================================================================
WITH seller_rev AS (
    SELECT
        seller_id,
        COUNT(DISTINCT order_id) AS delivered_orders,
        CAST(SUM(price) AS DECIMAL(18, 2)) AS seller_revenue
    FROM gold.v_order_items
    WHERE order_status = 'delivered'
    GROUP BY seller_id
),
ranked AS (
    SELECT
        seller_id,
        delivered_orders,
        seller_revenue,
        ROW_NUMBER() OVER (ORDER BY seller_revenue DESC) AS seller_rank,
        COUNT(*) OVER () AS total_sellers,
        SUM(seller_revenue) OVER () AS total_revenue
    FROM seller_rev
)
SELECT
    CASE
        WHEN seller_rank <= CEILING(total_sellers * 0.10) THEN 'Top 10% Sellers'
        WHEN seller_rank <= CEILING(total_sellers * 0.20) THEN 'Top 11-20% Sellers'
        ELSE 'Bottom 80% Sellers'
    END AS seller_tier,
    COUNT(*) AS seller_count,
    CAST(SUM(seller_revenue) AS DECIMAL(18, 2)) AS tier_revenue,
    CAST(100.0 * SUM(seller_revenue) / NULLIF(MAX(total_revenue), 0) AS DECIMAL(10, 2)) AS revenue_share_pct
FROM ranked
GROUP BY
    CASE
        WHEN seller_rank <= CEILING(total_sellers * 0.10) THEN 'Top 10% Sellers'
        WHEN seller_rank <= CEILING(total_sellers * 0.20) THEN 'Top 11-20% Sellers'
        ELSE 'Bottom 80% Sellers'
    END
ORDER BY revenue_share_pct DESC;
GO

-- ============================================================================
-- Q7a: Payment Method Mix (Delivered Orders, Preserving Split Payments)
-- Export: Exports/q7a_payment_mix.csv
-- ============================================================================
SELECT
    p.payment_type,
    COUNT(*) AS payment_rows,
    COUNT(DISTINCT p.order_id) AS unique_orders,
    CAST(SUM(p.payment_value) AS DECIMAL(18, 2)) AS total_paid,
    CAST(
        100.0 * SUM(p.payment_value) / NULLIF(SUM(SUM(p.payment_value)) OVER (), 0)
        AS DECIMAL(10, 2)
    ) AS payment_share_pct,
    CAST(AVG(CAST(p.payment_installments AS DECIMAL(10, 2))) AS DECIMAL(10, 2)) AS avg_installments
FROM clean.order_payments AS p
INNER JOIN clean.orders AS o
    ON p.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY p.payment_type
ORDER BY total_paid DESC;
GO

-- ============================================================================
-- Q7b: Same-State vs. Cross-State Shipping Burden
-- Export: Exports/q7b_shipping_routes.csv
-- ============================================================================
SELECT
    shipping_route_type AS route_type,
    COUNT(*) AS item_count,
    COUNT(DISTINCT order_id) AS order_count,
    CAST(AVG(freight_value) AS DECIMAL(10, 2)) AS avg_freight_value,
    CAST(AVG(price) AS DECIMAL(10, 2)) AS avg_item_price,
    CAST(100.0 * SUM(freight_value) / NULLIF(SUM(price), 0) AS DECIMAL(10, 2)) AS weighted_freight_pct
FROM gold.v_order_items
WHERE order_status = 'delivered'
GROUP BY shipping_route_type
ORDER BY shipping_route_type;
GO