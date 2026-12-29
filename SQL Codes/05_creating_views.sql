USE OlistSQLproject; -- switch to project database
GO -- execute this batch

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'gold') -- check if gold schema exists
    EXEC('CREATE SCHEMA gold'); -- create gold schema if missing
GO -- execute this batch

CREATE OR ALTER VIEW gold.v_order_summary AS -- create/replace 1-row-per-order view
WITH items_agg AS ( -- CTE 1: roll up items per order
    SELECT -- select order-level item metrics
        order_id, -- order grouping key
        COUNT(*) AS item_count, -- count line items in order
        COUNT(DISTINCT seller_id) AS seller_count, -- count unique sellers in order
        SUM(price) AS items_revenue, -- sum product prices only
        SUM(freight_value) AS total_freight, -- sum shipping fees
        SUM(price + freight_value) AS order_gmv -- sum products plus shipping
    FROM clean.order_items -- read cleaned items table
    GROUP BY order_id -- collapse to 1 row per order
), -- separate next CTE
payments_agg AS ( -- CTE 2: roll up payments per order
    SELECT -- select order-level payment metrics
        order_id, -- order grouping key
        COUNT(*) AS payment_count, -- count payment rows
        SUM(payment_value) AS total_paid, -- sum total amount paid
        MAX(payment_installments) AS max_installments -- highest installment count
    FROM clean.order_payments -- read cleaned payments table
    GROUP BY order_id -- collapse to 1 row per order
), -- separate next CTE
primary_payment AS ( -- CTE 3: pick 1 main payment type
    SELECT -- keep winning payment row
        order_id, -- order key to join back
        payment_type AS primary_payment_type -- rename dominant method column
    FROM ( -- rank payments inside each order
        SELECT -- pull columns needed to rank
            order_id, -- order identifier
            payment_type, -- credit_card, boleto, voucher, etc.
            ROW_NUMBER() OVER ( -- assign rank 1, 2, 3...
                PARTITION BY order_id -- restart ranking per order
                ORDER BY payment_value DESC, -- highest payment wins first
                         payment_sequential ASC -- tie-break by earliest sequence
            ) AS rn -- rank column alias
        FROM clean.order_payments -- read cleaned payments table
    ) AS p -- alias required for subquery
    WHERE rn = 1 -- keep only #1 payment method
), -- separate next CTE
reviews_agg AS ( -- CTE 4: roll up reviews per order
    SELECT -- select order-level review metrics
        order_id, -- order grouping key
        COUNT(*) AS review_count, -- count reviews for this order
        CAST( -- format final average score
            AVG( -- calculate mean review score
                CAST(review_score AS DECIMAL(5,2)) -- cast INT so decimals stay
            ) -- close AVG function
            AS DECIMAL(4,2) -- keep 2 decimal places
        ) AS avg_review_score -- column alias
    FROM clean.order_reviews -- read cleaned reviews table
    GROUP BY order_id -- collapse to 1 row per order
) -- end of CTEs
SELECT -- choose columns for final view
    o.order_id, -- unique order ID (view grain)
    c.customer_unique_id, -- real buyer ID (repeat buyers)
    c.customer_city, -- cleaned buyer city
    c.customer_state, -- 2-letter buyer state code
    g.avg_lat AS customer_lat, -- zip-averaged latitude for maps
    g.avg_lng AS customer_lng, -- zip-averaged longitude for maps
    o.order_status, -- delivered, canceled, shipped, etc.
    o.purchased_at, -- purchase timestamp
    DATEFROMPARTS( -- build first day of order month
        YEAR(o.purchased_at), -- extract purchase year
        MONTH(o.purchased_at), -- extract purchase month
        1 -- set day to 1st
    ) AS order_month, -- column alias for monthly charts
    o.approved_at, -- payment approval timestamp
    o.delivered_carrier_at, -- handoff to carrier timestamp
    o.delivered_customer_at, -- delivery to customer timestamp
    o.estimated_delivery_date, -- promised delivery date
    CAST( -- format approval duration
        DATEDIFF(MINUTE, o.purchased_at, o.approved_at) / 60.0 -- decimal hours to approve
        AS DECIMAL(10,2) -- round to 2 decimal places
    ) AS hours_to_approve, -- column alias
    DATEDIFF( -- count whole days
        DAY, o.approved_at, o.delivered_carrier_at -- approval to carrier handoff
    ) AS days_approve_to_carrier, -- seller prep time alias
    DATEDIFF( -- count whole days
        DAY, o.delivered_carrier_at, o.delivered_customer_at -- carrier to customer
    ) AS days_carrier_to_customer, -- transit time alias
    DATEDIFF( -- count whole days
        DAY, o.purchased_at, o.delivered_customer_at -- purchase to delivery
    ) AS total_delivery_days, -- end-to-end delivery time alias
    DATEDIFF( -- compute SLA delay in days
        DAY, -- measure in calendar days
        o.estimated_delivery_date, -- promised date
        CAST(o.delivered_customer_at AS DATE) -- actual delivery date only
    ) AS delivery_delay_days, -- >0 late, <=0 on time/early
    COALESCE(ia.item_count, 0) AS item_count, -- 0 if order has no items
    COALESCE(ia.seller_count, 0) AS seller_count, -- 0 if order has no items
    COALESCE(ia.items_revenue, 0.00) AS items_revenue, -- 0.00 if no items
    COALESCE(ia.total_freight, 0.00) AS total_freight, -- 0.00 if no items
    COALESCE(ia.order_gmv, 0.00) AS order_gmv, -- 0.00 if no items
    COALESCE(pa.payment_count, 0) AS payment_count, -- 0 if no payment rows
    COALESCE(pa.total_paid, 0.00) AS total_paid, -- 0.00 if no payment rows
    pa.max_installments, -- NULL if no payment row
    pp.primary_payment_type, -- NULL if no payment row
    COALESCE(ra.review_count, 0) AS review_count, -- 0 if unreviewed
    ra.avg_review_score -- NULL if unreviewed (never 0)
FROM clean.orders AS o -- base table: 1 row per order
INNER JOIN clean.customers AS c -- attach buyer details (FK match)
    ON o.customer_id = c.customer_id -- join on per-order customer_id
LEFT JOIN clean.geolocation AS g -- keep orders missing zip coords
    ON c.zip_code_prefix = g.zip_code_prefix -- 1-to-1 zip match
LEFT JOIN items_agg AS ia -- keep orders with 0 items
    ON o.order_id = ia.order_id -- safe 1-to-1 join
LEFT JOIN payments_agg AS pa -- keep orders with 0 payments
    ON o.order_id = pa.order_id -- safe 1-to-1 join
LEFT JOIN primary_payment AS pp -- attach main payment type
    ON o.order_id = pp.order_id -- safe 1-to-1 join
LEFT JOIN reviews_agg AS ra -- keep orders with no reviews
    ON o.order_id = ra.order_id; -- safe 1-to-1 join
GO -- execute this batch

CREATE OR ALTER VIEW gold.v_order_items AS -- create/replace 1-row-per-item view
SELECT -- choose line-item columns
    oi.order_id, -- parent order ID
    oi.order_item_id, -- item line number in order
    o.order_status, -- parent order status
    o.purchased_at, -- parent purchase timestamp
    DATEFROMPARTS( -- build first day of order month
        YEAR(o.purchased_at), -- extract purchase year
        MONTH(o.purchased_at), -- extract purchase month
        1 -- set day to 1st
    ) AS order_month, -- column alias for monthly charts
    c.customer_unique_id, -- real buyer ID
    oi.product_id, -- product identifier
    p.category_name_en, -- English product category
    oi.seller_id, -- seller identifier
    s.seller_city, -- cleaned seller city
    s.seller_state, -- 2-letter seller state code
    c.customer_state, -- 2-letter buyer state code
    oi.price, -- item unit price
    oi.freight_value, -- item shipping fee
    (oi.price + oi.freight_value) AS line_gmv, -- item price plus shipping
    CASE -- classify shipping route
        WHEN s.seller_state = c.customer_state -- check if states match
            THEN 'Same State' -- seller and buyer same state
        ELSE 'Cross-State' -- shipped across state lines
    END AS shipping_route_type -- route label column alias
FROM clean.order_items AS oi -- base table: 1 row per item
INNER JOIN clean.orders AS o -- attach order info (FK safe)
    ON oi.order_id = o.order_id -- match parent order ID
INNER JOIN clean.customers AS c -- attach buyer info (FK safe)
    ON o.customer_id = c.customer_id -- match order's customer_id
INNER JOIN clean.products AS p -- attach product category (FK safe)
    ON oi.product_id = p.product_id -- match product_id
INNER JOIN clean.sellers AS s -- attach seller location (FK safe)
    ON oi.seller_id = s.seller_id; -- match seller_id
GO -- execute this batch




