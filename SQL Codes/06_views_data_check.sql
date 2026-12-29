USE OlistSQLproject; -- switch to project database
GO -- execute this batch

SELECT -- check 1: order count parity
    'order_count' AS metric, -- check name label
    (SELECT CAST(COUNT(*) AS DECIMAL(18,2)) -- count as decimal for UNION
     FROM clean.orders) AS clean_total, -- count from clean.orders
    (SELECT CAST(COUNT(*) AS DECIMAL(18,2)) -- count as decimal for UNION
     FROM gold.v_order_summary) AS gold_total, -- count from order view
    (SELECT CAST(COUNT(*) AS DECIMAL(18,2)) -- gold count
     FROM gold.v_order_summary) -- source for gold count
    - (SELECT CAST(COUNT(*) AS DECIMAL(18,2)) -- subtract clean count
       FROM clean.orders) AS diff -- must equal 0.00
UNION ALL -- append next check row
SELECT -- check 2: product price in order view
    'items_price_order_view', -- check name label
    (SELECT CAST(COALESCE(SUM(price), 0) AS DECIMAL(18,2)) -- true price sum
     FROM clean.order_items), -- source clean items table
    (SELECT CAST(COALESCE(SUM(items_revenue), 0) AS DECIMAL(18,2)) -- view price sum
     FROM gold.v_order_summary), -- source order view
    (SELECT CAST(COALESCE(SUM(items_revenue), 0) AS DECIMAL(18,2)) -- view price sum
     FROM gold.v_order_summary) -- source order view
    - (SELECT CAST(COALESCE(SUM(price), 0) AS DECIMAL(18,2)) -- subtract true sum
       FROM clean.order_items) -- must equal 0.00
UNION ALL -- append next check row
SELECT -- check 3: product price in item view
    'items_price_items_view', -- check name label
    (SELECT CAST(COALESCE(SUM(price), 0) AS DECIMAL(18,2)) -- true price sum
     FROM clean.order_items), -- source clean items table
    (SELECT CAST(COALESCE(SUM(price), 0) AS DECIMAL(18,2)) -- item view price sum
     FROM gold.v_order_items), -- source item view
    (SELECT CAST(COALESCE(SUM(price), 0) AS DECIMAL(18,2)) -- item view price sum
     FROM gold.v_order_items) -- source item view
    - (SELECT CAST(COALESCE(SUM(price), 0) AS DECIMAL(18,2)) -- subtract true sum
       FROM clean.order_items) -- must equal 0.00
UNION ALL -- append next check row
SELECT -- check 4: shipping/freight total parity
    'freight_sum', -- check name label
    (SELECT CAST(COALESCE(SUM(freight_value), 0) AS DECIMAL(18,2)) -- true freight sum
     FROM clean.order_items), -- source clean items table
    (SELECT CAST(COALESCE(SUM(total_freight), 0) AS DECIMAL(18,2)) -- view freight sum
     FROM gold.v_order_summary), -- source order view
    (SELECT CAST(COALESCE(SUM(total_freight), 0) AS DECIMAL(18,2)) -- view freight sum
     FROM gold.v_order_summary) -- source order view
    - (SELECT CAST(COALESCE(SUM(freight_value), 0) AS DECIMAL(18,2)) -- subtract true sum
       FROM clean.order_items) -- must equal 0.00
UNION ALL -- append next check row
SELECT -- check 5: payment total parity
    'payments_sum', -- check name label
    (SELECT CAST(COALESCE(SUM(payment_value), 0) AS DECIMAL(18,2)) -- true payment sum
     FROM clean.order_payments), -- source clean payments table
    (SELECT CAST(COALESCE(SUM(total_paid), 0) AS DECIMAL(18,2)) -- view payment sum
     FROM gold.v_order_summary), -- source order view
    (SELECT CAST(COALESCE(SUM(total_paid), 0) AS DECIMAL(18,2)) -- view payment sum
     FROM gold.v_order_summary) -- source order view
    - (SELECT CAST(COALESCE(SUM(payment_value), 0) AS DECIMAL(18,2)) -- subtract true sum
       FROM clean.order_payments); -- must equal 0.00

SELECT -- check duplicate order IDs
    order_id, -- order key being tested
    COUNT(*) AS dup_cnt -- number of times it appears
FROM gold.v_order_summary -- test order view
GROUP BY order_id -- group identical order IDs
HAVING COUNT(*) > 1; -- return duplicates only (expect 0 rows)

SELECT -- check duplicate line items
    order_id, -- composite key part 1
    order_item_id, -- composite key part 2
    COUNT(*) AS dup_cnt -- number of times pair appears
FROM gold.v_order_items -- test item view
GROUP BY order_id, order_item_id -- group identical pairs
HAVING COUNT(*) > 1; -- return duplicates only (expect 0 rows)

SELECT -- audit expected gaps & anomalies
    COUNT(*) AS total_orders, -- total orders in view
    SUM(CASE WHEN customer_lat IS NULL THEN 1 ELSE 0 END) AS orders_missing_coords, -- missing zip in geolocation
    SUM(CASE WHEN item_count = 0 THEN 1 ELSE 0 END) AS orders_without_items, -- orders with 0 line items
    SUM(CASE WHEN payment_count = 0 THEN 1 ELSE 0 END) AS orders_without_payments, -- orders with 0 payments
    SUM(CASE WHEN order_status = 'delivered' -- check delivered orders only
              AND delivered_customer_at < purchased_at -- delivered before purchased
             THEN 1 ELSE 0 END) AS delivered_before_purchase, -- timestamp error count
    SUM(CASE WHEN order_status = 'delivered' -- check delivered orders only
              AND delivered_carrier_at < approved_at -- shipped before approved
             THEN 1 ELSE 0 END) AS carrier_before_approved, -- timestamp error count
    SUM(CASE WHEN approved_at < purchased_at -- approved before purchased
             THEN 1 ELSE 0 END) AS approved_before_purchase -- timestamp error count
FROM gold.v_order_summary; -- audit finished order view

SELECT -- inspect GMV vs paid differences
    SUM(CASE WHEN order_gmv <> total_paid THEN 1 ELSE 0 END) AS orders_with_gmv_paid_gap, -- orders where paid != GMV
    SUM(total_paid - order_gmv) AS net_paid_minus_gmv -- net difference (vouchers/cancels)
FROM gold.v_order_summary; -- compare at order grain
GO -- execute this batch

SELECT
    CASE WHEN item_count = 0 THEN 'No items (order_gmv = 0)' ELSE 'Has items' END AS bucket,
    order_status,
    COUNT(*) AS orders_cnt,
    SUM(total_paid - order_gmv) AS net_gap
FROM gold.v_order_summary
WHERE order_gmv <> total_paid
GROUP BY
    CASE WHEN item_count = 0 THEN 'No items (order_gmv = 0)' ELSE 'Has items' END,
    order_status
ORDER BY net_gap DESC;