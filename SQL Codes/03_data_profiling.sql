/*
  OlistSQLproject - Fast Data Profiling & Audit (Bronze / raw layer)
  File:    03_data_profiling.sql
  Note:    Read-only audit designed to run in seconds. Reads raw.geolocation
           once into #geo_summary and casts MAX columns before DISTINCT/GROUP BY/JOIN.
*/

USE OlistSQLproject;
GO

SET NOCOUNT ON;

-- Read ~1M-row raw.geolocation ONCE into a compact summary (~20k-30k rows)
DROP TABLE IF EXISTS #geo_summary;

SELECT
    CAST(TRIM(geolocation_zip_code_prefix) AS NVARCHAR(20)) AS zip_code_prefix,
    CAST(TRIM(geolocation_city) AS NVARCHAR(100))           AS geolocation_city,
    COUNT(*)                                                AS rows_cnt
INTO #geo_summary
FROM raw.geolocation
GROUP BY
    CAST(TRIM(geolocation_zip_code_prefix) AS NVARCHAR(20)),
    CAST(TRIM(geolocation_city) AS NVARCHAR(100));

-- =========================================================================
-- 1. IMPORT ARTIFACTS (hidden \r, stray quotes, UTF-8 BOM)
-- =========================================================================
SELECT
    'raw.orders' AS table_name,
    SUM(CASE WHEN CHARINDEX(CHAR(13), order_estimated_delivery_date) > 0 THEN 1 ELSE 0 END) AS trailing_cr,
    SUM(CASE WHEN CHARINDEX('"', order_id) > 0 THEN 1 ELSE 0 END) AS quotes_in_id,
    SUM(CASE WHEN UNICODE(LEFT(order_id, 1)) = 65279 THEN 1 ELSE 0 END) AS bom_prefix
FROM raw.orders
UNION ALL
SELECT
    'raw.customers',
    SUM(CASE WHEN CHARINDEX(CHAR(13), customer_state) > 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN CHARINDEX('"', customer_id) > 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN UNICODE(LEFT(customer_id, 1)) = 65279 THEN 1 ELSE 0 END)
FROM raw.customers
UNION ALL
SELECT
    'raw.sellers',
    SUM(CASE WHEN CHARINDEX(CHAR(13), seller_state) > 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN CHARINDEX('"', seller_id) > 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN UNICODE(LEFT(seller_id, 1)) = 65279 THEN 1 ELSE 0 END)
FROM raw.sellers
UNION ALL
SELECT
    'raw.category_translation',
    SUM(CASE WHEN CHARINDEX(CHAR(13), product_category_name_english) > 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN CHARINDEX('"', product_category_name) > 0 THEN 1 ELSE 0 END),
    SUM(CASE WHEN UNICODE(LEFT(product_category_name, 1)) = 65279 THEN 1 ELSE 0 END)
FROM raw.category_translation;

-- =========================================================================
-- 2. ROW COUNTS, DISTINCT KEYS & COMPOSITE KEY DUPLICATES
-- =========================================================================
SELECT 'orders (order_id)' AS table_key, COUNT(*) AS total_rows, COUNT(DISTINCT CAST(TRIM(order_id) AS NVARCHAR(50))) AS distinct_keys FROM raw.orders
UNION ALL
SELECT 'customers (customer_id)', COUNT(*), COUNT(DISTINCT CAST(TRIM(customer_id) AS NVARCHAR(50))) FROM raw.customers
UNION ALL
SELECT 'customers (customer_unique_id)', COUNT(*), COUNT(DISTINCT CAST(TRIM(customer_unique_id) AS NVARCHAR(50))) FROM raw.customers
UNION ALL
SELECT 'products (product_id)', COUNT(*), COUNT(DISTINCT CAST(TRIM(product_id) AS NVARCHAR(50))) FROM raw.products
UNION ALL
SELECT 'sellers (seller_id)', COUNT(*), COUNT(DISTINCT CAST(TRIM(seller_id) AS NVARCHAR(50))) FROM raw.sellers
UNION ALL
SELECT 'order_reviews (review_id)', COUNT(*), COUNT(DISTINCT CAST(TRIM(review_id) AS NVARCHAR(50))) FROM raw.order_reviews
UNION ALL
SELECT 'order_reviews (order_id)', COUNT(*), COUNT(DISTINCT CAST(TRIM(order_id) AS NVARCHAR(50))) FROM raw.order_reviews
UNION ALL
SELECT 'geolocation (zip_code_prefix)', SUM(rows_cnt), COUNT(DISTINCT zip_code_prefix) FROM #geo_summary;

-- Composite PK duplicate checks (both should return 0 rows)
SELECT
    CAST(TRIM(order_id) AS NVARCHAR(50)) AS order_id,
    CAST(TRIM(order_item_id) AS NVARCHAR(20)) AS order_item_id,
    COUNT(*) AS dup_cnt
FROM raw.order_items
GROUP BY
    CAST(TRIM(order_id) AS NVARCHAR(50)),
    CAST(TRIM(order_item_id) AS NVARCHAR(20))
HAVING COUNT(*) > 1;

SELECT
    CAST(TRIM(order_id) AS NVARCHAR(50)) AS order_id,
    CAST(TRIM(payment_sequential) AS NVARCHAR(20)) AS payment_sequential,
    COUNT(*) AS dup_cnt
FROM raw.order_payments
GROUP BY
    CAST(TRIM(order_id) AS NVARCHAR(50)),
    CAST(TRIM(payment_sequential) AS NVARCHAR(20))
HAVING COUNT(*) > 1;

-- =========================================================================
-- 3. NULLS, BLANKS & TYPE-CAST FAILURES
-- =========================================================================
SELECT
    CAST(TRIM(order_status) AS NVARCHAR(30)) AS order_status,
    COUNT(*) AS total_orders,
    SUM(CASE WHEN TRY_CAST(NULLIF(TRIM(order_purchase_timestamp), '') AS DATETIME2) IS NULL THEN 1 ELSE 0 END) AS bad_purchase_dt,
    SUM(CASE WHEN NULLIF(TRIM(order_delivered_customer_date), '') IS NULL THEN 1 ELSE 0 END) AS null_delivered_dt
FROM raw.orders
GROUP BY CAST(TRIM(order_status) AS NVARCHAR(30))
ORDER BY total_orders DESC;

SELECT
    COUNT(*) AS total_products,
    SUM(CASE WHEN NULLIF(TRIM(product_category_name), '') IS NULL THEN 1 ELSE 0 END) AS missing_category,
    SUM(CASE WHEN TRY_CAST(NULLIF(TRIM(product_weight_g), '') AS INT) IS NULL THEN 1 ELSE 0 END) AS missing_weight
FROM raw.products;

SELECT
    COUNT(*) AS total_items,
    SUM(CASE WHEN price_val IS NULL OR price_val <= 0 THEN 1 ELSE 0 END) AS invalid_price,
    SUM(CASE WHEN freight_val IS NULL OR freight_val < 0 THEN 1 ELSE 0 END) AS invalid_freight
FROM (
    SELECT
        TRY_CAST(TRIM(price) AS DECIMAL(10, 2)) AS price_val,
        TRY_CAST(TRIM(REPLACE(freight_value, CHAR(13), '')) AS DECIMAL(10, 2)) AS freight_val
    FROM raw.order_items
) AS oi;

-- =========================================================================
-- 4. ORPHAN RECORDS & REFERENTIAL INTEGRITY
-- =========================================================================
SELECT
    CAST(TRIM(o.order_status) AS NVARCHAR(30)) AS order_status,
    COUNT(*) AS orders_without_items
FROM raw.orders AS o
LEFT JOIN (
    SELECT DISTINCT CAST(TRIM(order_id) AS NVARCHAR(50)) AS order_id
    FROM raw.order_items
) AS oi
    ON CAST(TRIM(o.order_id) AS NVARCHAR(50)) = oi.order_id
WHERE oi.order_id IS NULL
GROUP BY CAST(TRIM(o.order_status) AS NVARCHAR(30))
ORDER BY orders_without_items DESC
OPTION (HASH JOIN);

SELECT
    LOWER(CAST(TRIM(p.product_category_name) AS NVARCHAR(100))) AS untranslated_category,
    COUNT(*) AS product_count
FROM raw.products AS p
LEFT JOIN raw.category_translation AS t
    ON LOWER(CAST(TRIM(p.product_category_name) AS NVARCHAR(100)))
     = LOWER(CAST(TRIM(t.product_category_name) AS NVARCHAR(100)))
WHERE NULLIF(TRIM(p.product_category_name), '') IS NOT NULL
  AND t.product_category_name IS NULL
GROUP BY LOWER(CAST(TRIM(p.product_category_name) AS NVARCHAR(100)))
OPTION (HASH JOIN);

SELECT
    (SELECT COUNT(DISTINCT CAST(TRIM(c.customer_zip_code_prefix) AS NVARCHAR(20)))
     FROM raw.customers AS c
     LEFT JOIN (SELECT DISTINCT zip_code_prefix FROM #geo_summary) AS g
         ON CAST(TRIM(c.customer_zip_code_prefix) AS NVARCHAR(20)) = g.zip_code_prefix
     WHERE g.zip_code_prefix IS NULL) AS missing_customer_zips,
    (SELECT COUNT(DISTINCT CAST(TRIM(s.seller_zip_code_prefix) AS NVARCHAR(20)))
     FROM raw.sellers AS s
     LEFT JOIN (SELECT DISTINCT zip_code_prefix FROM #geo_summary) AS g
         ON CAST(TRIM(s.seller_zip_code_prefix) AS NVARCHAR(20)) = g.zip_code_prefix
     WHERE g.zip_code_prefix IS NULL) AS missing_seller_zips;

-- =========================================================================
-- 5. DATE RANGES, LOGIC ANOMALIES & PARTIAL EDGE MONTHS
-- =========================================================================
SELECT
    MIN(purchased_at) AS min_purchase,
    MAX(purchased_at) AS max_purchase,
    SUM(CASE WHEN approved_at IS NULL THEN 1 ELSE 0 END) AS null_approved_dt,
    SUM(CASE WHEN carrier_at IS NULL THEN 1 ELSE 0 END) AS null_carrier_dt,
    SUM(CASE WHEN delivered_at < purchased_at THEN 1 ELSE 0 END) AS delivered_before_purchase,
    SUM(CASE WHEN approved_at < purchased_at THEN 1 ELSE 0 END) AS approved_before_purchase
FROM (
    SELECT
        TRY_CAST(NULLIF(TRIM(order_purchase_timestamp), '') AS DATETIME2)      AS purchased_at,
        TRY_CAST(NULLIF(TRIM(order_approved_at), '') AS DATETIME2)             AS approved_at,
        TRY_CAST(NULLIF(TRIM(order_delivered_carrier_date), '') AS DATETIME2)  AS carrier_at,
        TRY_CAST(NULLIF(TRIM(order_delivered_customer_date), '') AS DATETIME2) AS delivered_at
    FROM raw.orders
) AS o;

SELECT
    DATEFROMPARTS(YEAR(purchased_at), MONTH(purchased_at), 1) AS order_month,
    COUNT(*) AS orders_in_month
FROM (
    SELECT TRY_CAST(NULLIF(TRIM(order_purchase_timestamp), '') AS DATETIME2) AS purchased_at
    FROM raw.orders
) AS o
WHERE purchased_at IS NOT NULL
GROUP BY DATEFROMPARTS(YEAR(purchased_at), MONTH(purchased_at), 1)
ORDER BY order_month;

-- =========================================================================
-- 6. SPELLING VARIANTS, PAYMENTS & REVIEW DISTRIBUTIONS
-- =========================================================================
SELECT TOP 20
    geolocation_city,
    SUM(rows_cnt) AS rows_cnt
FROM #geo_summary
WHERE geolocation_city LIKE '%s%o paulo%'
GROUP BY geolocation_city
ORDER BY rows_cnt DESC;

SELECT
    payment_type,
    COUNT(*) AS cnt,
    SUM(CASE WHEN payment_val = 0 THEN 1 ELSE 0 END) AS zero_value_cnt,
    SUM(CASE WHEN payment_val IS NULL OR payment_val < 0 THEN 1 ELSE 0 END) AS bad_value_cnt,
    SUM(CASE WHEN installments_val = 0 THEN 1 ELSE 0 END) AS zero_installment_cnt
FROM (
    SELECT
        LOWER(CAST(TRIM(payment_type) AS NVARCHAR(30))) AS payment_type,
        TRY_CAST(TRIM(REPLACE(payment_value, CHAR(13), '')) AS DECIMAL(10, 2)) AS payment_val,
        TRY_CAST(TRIM(payment_installments) AS INT) AS installments_val
    FROM raw.order_payments
) AS p
GROUP BY payment_type
ORDER BY cnt DESC;

SELECT
    TRY_CAST(TRIM(review_score) AS INT) AS review_score,
    COUNT(*) AS cnt
FROM raw.order_reviews
GROUP BY TRY_CAST(TRIM(review_score) AS INT)
ORDER BY review_score;

DROP TABLE IF EXISTS #geo_summary;
SET NOCOUNT OFF;
GO