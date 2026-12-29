IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'clean')
    EXEC('CREATE SCHEMA clean');
GO

DROP TABLE IF EXISTS clean.order_reviews;
DROP TABLE IF EXISTS clean.order_payments;
DROP TABLE IF EXISTS clean.order_items;
DROP TABLE IF EXISTS clean.orders;
DROP TABLE IF EXISTS clean.products;
DROP TABLE IF EXISTS clean.sellers;
DROP TABLE IF EXISTS clean.customers;
DROP TABLE IF EXISTS clean.category_translation;
DROP TABLE IF EXISTS clean.geolocation;
GO
CREATE TABLE clean.geolocation (
    zip_code_prefix VARCHAR(10)   NOT NULL,
    avg_lat         DECIMAL(9, 6) NOT NULL,
    avg_lng         DECIMAL(9, 6) NOT NULL,
    city            NVARCHAR(100) NULL,
    state           CHAR(2)       NULL,
    CONSTRAINT PK_clean_geolocation PRIMARY KEY (zip_code_prefix)
);

WITH geo_cleaned AS (
    SELECT
        TRIM(REPLACE(geolocation_zip_code_prefix, '"', '')) AS zip_code_prefix,
        TRY_CAST(TRIM(geolocation_lat) AS DECIMAL(9, 6))    AS lat,
        TRY_CAST(TRIM(geolocation_lng) AS DECIMAL(9, 6))    AS lng,
        LOWER(TRIM(geolocation_city))                       AS city,
        UPPER(LEFT(TRIM(REPLACE(geolocation_state, CHAR(13), '')), 2)) AS state
    FROM raw.geolocation
    WHERE NULLIF(TRIM(geolocation_zip_code_prefix), '') IS NOT NULL
      AND TRY_CAST(TRIM(geolocation_lat) AS DECIMAL(9, 6)) BETWEEN -90 AND 90
      AND TRY_CAST(TRIM(geolocation_lng) AS DECIMAL(9, 6)) BETWEEN -180 AND 180
),
geo_city_mode AS (
    SELECT
        zip_code_prefix,
        city,
        state,
        ROW_NUMBER() OVER (
            PARTITION BY zip_code_prefix
            ORDER BY COUNT(*) DESC
        ) AS rn
    FROM geo_cleaned
    GROUP BY zip_code_prefix, city, state
)
INSERT INTO clean.geolocation (zip_code_prefix, avg_lat, avg_lng, city, state)
SELECT
    g.zip_code_prefix,
    CAST(AVG(g.lat) AS DECIMAL(9, 6)) AS avg_lat,
    CAST(AVG(g.lng) AS DECIMAL(9, 6)) AS avg_lng,
    m.city,
    m.state
FROM geo_cleaned AS g
INNER JOIN geo_city_mode AS m
    ON g.zip_code_prefix = m.zip_code_prefix AND m.rn = 1
GROUP BY g.zip_code_prefix, m.city, m.state;

USE OlistSQLproject;
GO

IF NOT EXISTS (SELECT 1 FROM sys.schemas WHERE name = 'clean')
    EXEC('CREATE SCHEMA clean');
GO

DROP TABLE IF EXISTS clean.order_reviews;
DROP TABLE IF EXISTS clean.order_payments;
DROP TABLE IF EXISTS clean.order_items;
DROP TABLE IF EXISTS clean.orders;
DROP TABLE IF EXISTS clean.products;
DROP TABLE IF EXISTS clean.sellers;
DROP TABLE IF EXISTS clean.customers;
DROP TABLE IF EXISTS clean.category_translation;
DROP TABLE IF EXISTS clean.geolocation;
GO

CREATE TABLE clean.geolocation (
    zip_code_prefix VARCHAR(10)   NOT NULL,
    avg_lat         DECIMAL(9, 6) NOT NULL,
    avg_lng         DECIMAL(9, 6) NOT NULL,
    city            NVARCHAR(100) NULL,
    state           CHAR(2)       NULL,
    CONSTRAINT PK_clean_geolocation PRIMARY KEY (zip_code_prefix)
);

WITH geo_cleaned AS (
    SELECT
        TRIM(REPLACE(geolocation_zip_code_prefix, '"', '')) AS zip_code_prefix,
        TRY_CAST(TRIM(geolocation_lat) AS DECIMAL(9, 6))    AS lat,
        TRY_CAST(TRIM(geolocation_lng) AS DECIMAL(9, 6))    AS lng,
        LOWER(TRIM(geolocation_city))                       AS city,
        UPPER(LEFT(TRIM(REPLACE(geolocation_state, CHAR(13), '')), 2)) AS state
    FROM raw.geolocation
    WHERE NULLIF(TRIM(geolocation_zip_code_prefix), '') IS NOT NULL
      AND TRY_CAST(TRIM(geolocation_lat) AS DECIMAL(9, 6)) BETWEEN -90 AND 90
      AND TRY_CAST(TRIM(geolocation_lng) AS DECIMAL(9, 6)) BETWEEN -180 AND 180
),
geo_city_mode AS (
    
    SELECT
        zip_code_prefix,
        city,
        state,
        ROW_NUMBER() OVER (
            PARTITION BY zip_code_prefix
            ORDER BY COUNT(*) DESC
        ) AS rn
    FROM geo_cleaned
    GROUP BY zip_code_prefix, city, state
)
INSERT INTO clean.geolocation (zip_code_prefix, avg_lat, avg_lng, city, state)
SELECT
    g.zip_code_prefix,
    CAST(AVG(g.lat) AS DECIMAL(9, 6)) AS avg_lat,
    CAST(AVG(g.lng) AS DECIMAL(9, 6)) AS avg_lng,
    m.city,
    m.state
FROM geo_cleaned AS g
INNER JOIN geo_city_mode AS m
    ON g.zip_code_prefix = m.zip_code_prefix AND m.rn = 1
GROUP BY g.zip_code_prefix, m.city, m.state;
GO

CREATE TABLE clean.category_translation (
    product_category_name         NVARCHAR(100) NOT NULL,
    product_category_name_english NVARCHAR(100) NOT NULL,
    CONSTRAINT PK_clean_category_translation PRIMARY KEY (product_category_name)
);

INSERT INTO clean.category_translation (product_category_name, product_category_name_english)
SELECT DISTINCT
    LOWER(TRIM(REPLACE(product_category_name, '"', ''))),
    LOWER(TRIM(REPLACE(REPLACE(product_category_name_english, '"', ''), CHAR(13), '')))
FROM raw.category_translation
WHERE NULLIF(TRIM(product_category_name), '') IS NOT NULL;
GO


CREATE TABLE clean.customers (
    customer_id        VARCHAR(32)   NOT NULL,
    customer_unique_id VARCHAR(32)   NOT NULL,
    zip_code_prefix    VARCHAR(10)   NOT NULL,
    customer_city      NVARCHAR(100) NOT NULL,
    customer_state     CHAR(2)       NOT NULL,
    CONSTRAINT PK_clean_customers PRIMARY KEY (customer_id)
);

INSERT INTO clean.customers (customer_id, customer_unique_id, zip_code_prefix, customer_city, customer_state)
SELECT
    TRIM(REPLACE(customer_id, '"', '')),
    TRIM(REPLACE(customer_unique_id, '"', '')),
    TRIM(REPLACE(customer_zip_code_prefix, '"', '')),
    LOWER(TRIM(REPLACE(customer_city, '"', ''))),
    UPPER(LEFT(TRIM(REPLACE(REPLACE(customer_state, '"', ''), CHAR(13), '')), 2))
FROM raw.customers
WHERE NULLIF(TRIM(customer_id), '') IS NOT NULL;
GO


CREATE TABLE clean.sellers (
    seller_id       VARCHAR(32)   NOT NULL,
    zip_code_prefix VARCHAR(10)   NOT NULL,
    seller_city     NVARCHAR(100) NOT NULL,
    seller_state    CHAR(2)       NOT NULL,
    CONSTRAINT PK_clean_sellers PRIMARY KEY (seller_id)
);

INSERT INTO clean.sellers (seller_id, zip_code_prefix, seller_city, seller_state)
SELECT
    TRIM(REPLACE(seller_id, '"', '')),
    TRIM(REPLACE(seller_zip_code_prefix, '"', '')),
    LOWER(TRIM(REPLACE(seller_city, '"', ''))),
    UPPER(LEFT(TRIM(REPLACE(REPLACE(seller_state, '"', ''), CHAR(13), '')), 2))
FROM raw.sellers
WHERE NULLIF(TRIM(seller_id), '') IS NOT NULL;
GO

CREATE TABLE clean.products (
    product_id                 VARCHAR(32)   NOT NULL,
    category_name_pt           NVARCHAR(100) NOT NULL,
    category_name_en           NVARCHAR(100) NOT NULL,
    product_name_length        INT           NULL,
    product_description_length INT           NULL,
    product_photos_qty         INT           NULL,
    product_weight_g           INT           NULL,
    product_length_cm          INT           NULL,
    product_height_cm          INT           NULL,
    product_width_cm           INT           NULL,
    CONSTRAINT PK_clean_products PRIMARY KEY (product_id)
);

INSERT INTO clean.products (
    product_id, category_name_pt, category_name_en,
    product_name_length, product_description_length, product_photos_qty,
    product_weight_g, product_length_cm, product_height_cm, product_width_cm
)
SELECT
    TRIM(REPLACE(p.product_id, '"', '')),
    COALESCE(NULLIF(LOWER(TRIM(p.product_category_name)), ''), 'unknown'),
    COALESCE(t.product_category_name_english, NULLIF(LOWER(TRIM(p.product_category_name)), ''), 'unknown'),
    TRY_CAST(NULLIF(TRIM(p.product_name_lenght), '') AS INT),
    TRY_CAST(NULLIF(TRIM(p.product_description_lenght), '') AS INT),
    TRY_CAST(NULLIF(TRIM(p.product_photos_qty), '') AS INT),
    TRY_CAST(NULLIF(TRIM(p.product_weight_g), '') AS INT),
    TRY_CAST(NULLIF(TRIM(p.product_length_cm), '') AS INT),
    TRY_CAST(NULLIF(TRIM(p.product_height_cm), '') AS INT),
    TRY_CAST(NULLIF(TRIM(REPLACE(p.product_width_cm, CHAR(13), '')), '') AS INT)
FROM raw.products AS p
LEFT JOIN clean.category_translation AS t
    ON LOWER(TRIM(p.product_category_name)) = t.product_category_name
WHERE NULLIF(TRIM(p.product_id), '') IS NOT NULL;
GO


CREATE TABLE clean.orders (
    order_id                VARCHAR(32) NOT NULL,
    customer_id             VARCHAR(32) NOT NULL,
    order_status            VARCHAR(30) NOT NULL,
    purchased_at            DATETIME2   NOT NULL,
    approved_at             DATETIME2   NULL,
    delivered_carrier_at    DATETIME2   NULL,
    delivered_customer_at   DATETIME2   NULL,
    estimated_delivery_date DATE        NULL,
    CONSTRAINT PK_clean_orders PRIMARY KEY (order_id),
    CONSTRAINT FK_clean_orders_customers FOREIGN KEY (customer_id)
        REFERENCES clean.customers(customer_id)
);

INSERT INTO clean.orders (
    order_id, customer_id, order_status,
    purchased_at, approved_at, delivered_carrier_at,
    delivered_customer_at, estimated_delivery_date
)
SELECT
    TRIM(REPLACE(o.order_id, '"', '')),
    TRIM(REPLACE(o.customer_id, '"', '')),
    LOWER(TRIM(o.order_status)),
    TRY_CAST(NULLIF(TRIM(o.order_purchase_timestamp), '') AS DATETIME2),
    TRY_CAST(NULLIF(TRIM(o.order_approved_at), '') AS DATETIME2),
    TRY_CAST(NULLIF(TRIM(o.order_delivered_carrier_date), '') AS DATETIME2),
    TRY_CAST(NULLIF(TRIM(o.order_delivered_customer_date), '') AS DATETIME2),
    TRY_CAST(NULLIF(TRIM(REPLACE(o.order_estimated_delivery_date, CHAR(13), '')), '') AS DATE)
FROM raw.orders AS o
INNER JOIN clean.customers AS c
    ON TRIM(REPLACE(o.customer_id, '"', '')) = c.customer_id
WHERE TRY_CAST(NULLIF(TRIM(o.order_purchase_timestamp), '') AS DATETIME2) IS NOT NULL;
GO

CREATE TABLE clean.order_items (
    order_id            VARCHAR(32)    NOT NULL,
    order_item_id       INT            NOT NULL,
    product_id          VARCHAR(32)    NOT NULL,
    seller_id           VARCHAR(32)    NOT NULL,
    shipping_limit_date DATETIME2      NULL,
    price               DECIMAL(10, 2) NOT NULL CHECK (price >= 0),
    freight_value       DECIMAL(10, 2) NOT NULL CHECK (freight_value >= 0),
    CONSTRAINT PK_clean_order_items PRIMARY KEY (order_id, order_item_id),
    CONSTRAINT FK_items_orders FOREIGN KEY (order_id) REFERENCES clean.orders(order_id),
    CONSTRAINT FK_items_products FOREIGN KEY (product_id) REFERENCES clean.products(product_id),
    CONSTRAINT FK_items_sellers FOREIGN KEY (seller_id) REFERENCES clean.sellers(seller_id)
);

INSERT INTO clean.order_items (
    order_id, order_item_id, product_id, seller_id,
    shipping_limit_date, price, freight_value
)
SELECT
    TRIM(REPLACE(oi.order_id, '"', '')),
    TRY_CAST(TRIM(oi.order_item_id) AS INT),
    TRIM(REPLACE(oi.product_id, '"', '')),
    TRIM(REPLACE(oi.seller_id, '"', '')),
    TRY_CAST(NULLIF(TRIM(oi.shipping_limit_date), '') AS DATETIME2),
    TRY_CAST(TRIM(oi.price) AS DECIMAL(10, 2)),
    TRY_CAST(TRIM(REPLACE(oi.freight_value, CHAR(13), '')) AS DECIMAL(10, 2))
FROM raw.order_items AS oi
INNER JOIN clean.orders AS o ON TRIM(REPLACE(oi.order_id, '"', '')) = o.order_id
INNER JOIN clean.products AS p ON TRIM(REPLACE(oi.product_id, '"', '')) = p.product_id
INNER JOIN clean.sellers AS s ON TRIM(REPLACE(oi.seller_id, '"', '')) = s.seller_id
WHERE TRY_CAST(TRIM(oi.order_item_id) AS INT) IS NOT NULL
  AND TRY_CAST(TRIM(oi.price) AS DECIMAL(10, 2)) >= 0
  AND TRY_CAST(TRIM(REPLACE(oi.freight_value, CHAR(13), '')) AS DECIMAL(10, 2)) >= 0;
GO

CREATE TABLE clean.order_payments (
    order_id             VARCHAR(32)    NOT NULL,
    payment_sequential   INT            NOT NULL,
    payment_type         VARCHAR(30)    NOT NULL,
    payment_installments INT            NOT NULL CHECK (payment_installments >= 0),
    payment_value        DECIMAL(10, 2) NOT NULL CHECK (payment_value >= 0),
    CONSTRAINT PK_clean_order_payments PRIMARY KEY (order_id, payment_sequential),
    CONSTRAINT FK_payments_orders FOREIGN KEY (order_id) REFERENCES clean.orders(order_id)
);

INSERT INTO clean.order_payments (
    order_id, payment_sequential, payment_type, payment_installments, payment_value
)
SELECT
    TRIM(REPLACE(op.order_id, '"', '')),
    TRY_CAST(TRIM(op.payment_sequential) AS INT),
    LOWER(TRIM(op.payment_type)),
    TRY_CAST(TRIM(op.payment_installments) AS INT),
    TRY_CAST(TRIM(REPLACE(op.payment_value, CHAR(13), '')) AS DECIMAL(10, 2))
FROM raw.order_payments AS op
INNER JOIN clean.orders AS o ON TRIM(REPLACE(op.order_id, '"', '')) = o.order_id
WHERE TRY_CAST(TRIM(op.payment_sequential) AS INT) IS NOT NULL
  AND TRY_CAST(TRIM(REPLACE(op.payment_value, CHAR(13), '')) AS DECIMAL(10, 2)) >= 0;
GO

CREATE TABLE clean.order_reviews (
    review_sk        INT IDENTITY(1, 1) NOT NULL,
    review_id        VARCHAR(32)        NOT NULL,
    order_id         VARCHAR(32)        NOT NULL,
    review_score     INT                NOT NULL CHECK (review_score BETWEEN 1 AND 5),
    comment_title    NVARCHAR(255)      NULL,
    comment_message  NVARCHAR(MAX)      NULL,
    created_at       DATETIME2          NULL,
    answered_at      DATETIME2          NULL,
    CONSTRAINT PK_clean_order_reviews PRIMARY KEY (review_sk),
    CONSTRAINT FK_reviews_orders FOREIGN KEY (order_id) REFERENCES clean.orders(order_id)
);

INSERT INTO clean.order_reviews (
    review_id, order_id, review_score, comment_title, comment_message, created_at, answered_at
)
SELECT
    TRIM(REPLACE(r.review_id, '"', '')),
    TRIM(REPLACE(r.order_id, '"', '')),
    TRY_CAST(TRIM(r.review_score) AS INT),
    NULLIF(TRIM(r.review_comment_title), ''),
    NULLIF(TRIM(r.review_comment_message), ''),
    TRY_CAST(NULLIF(TRIM(r.review_creation_date), '') AS DATETIME2),
    TRY_CAST(NULLIF(TRIM(REPLACE(r.review_answer_timestamp, CHAR(13), '')), '') AS DATETIME2)
FROM raw.order_reviews AS r
INNER JOIN clean.orders AS o ON TRIM(REPLACE(r.order_id, '"', '')) = o.order_id
WHERE TRY_CAST(TRIM(r.review_score) AS INT) BETWEEN 1 AND 5;
GO