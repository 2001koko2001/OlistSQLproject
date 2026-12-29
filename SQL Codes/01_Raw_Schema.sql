CREATE DATABASE OlistSQLproject;
GO

USE OlistSQLproject;
GO

IF NOT EXISTS (SELECT * FROM sys.schemas WHERE name = 'raw')
BEGIN
    EXEC('CREATE SCHEMA raw');
END
GO

-- 1. Orders
CREATE TABLE raw.orders (
    order_id                        NVARCHAR(MAX),
    customer_id                     NVARCHAR(MAX),
    order_status                    NVARCHAR(MAX),
    order_purchase_timestamp        NVARCHAR(MAX),
    order_approved_at               NVARCHAR(MAX),
    order_delivered_carrier_date    NVARCHAR(MAX),
    order_delivered_customer_date   NVARCHAR(MAX),
    order_estimated_delivery_date   NVARCHAR(MAX)
);

-- 2. Customers
CREATE TABLE raw.customers (
    customer_id                     NVARCHAR(MAX),
    customer_unique_id              NVARCHAR(MAX),
    customer_zip_code_prefix        NVARCHAR(MAX),
    customer_city                   NVARCHAR(MAX),
    customer_state                  NVARCHAR(MAX)
);

-- 3. Order Items
CREATE TABLE raw.order_items (
    order_id                        NVARCHAR(MAX),
    order_item_id                   NVARCHAR(MAX),
    product_id                      NVARCHAR(MAX),
    seller_id                       NVARCHAR(MAX),
    shipping_limit_date             NVARCHAR(MAX),
    price                           NVARCHAR(MAX),
    freight_value                   NVARCHAR(MAX)
);

-- 4. Order Payments
CREATE TABLE raw.order_payments (
    order_id                        NVARCHAR(MAX),
    payment_sequential              NVARCHAR(MAX),
    payment_type                    NVARCHAR(MAX),
    payment_installments            NVARCHAR(MAX),
    payment_value                   NVARCHAR(MAX)
);

-- 5. Order Reviews
CREATE TABLE raw.order_reviews (
    review_id                       NVARCHAR(MAX),
    order_id                        NVARCHAR(MAX),
    review_score                    NVARCHAR(MAX),
    review_comment_title            NVARCHAR(MAX),
    review_comment_message          NVARCHAR(MAX),
    review_creation_date            NVARCHAR(MAX),
    review_answer_timestamp         NVARCHAR(MAX)
);

-- 6. Products
CREATE TABLE raw.products (
    product_id                      NVARCHAR(MAX),
    product_category_name           NVARCHAR(MAX),
    product_name_lenght             NVARCHAR(MAX), -- spelled 'lenght' in Kaggle CSV
    product_description_lenght      NVARCHAR(MAX), -- spelled 'lenght' in Kaggle CSV
    product_photos_qty              NVARCHAR(MAX),
    product_weight_g                NVARCHAR(MAX),
    product_length_cm               NVARCHAR(MAX),
    product_height_cm               NVARCHAR(MAX),
    product_width_cm                NVARCHAR(MAX)
);

-- 7. Sellers
CREATE TABLE raw.sellers (
    seller_id                       NVARCHAR(MAX),
    seller_zip_code_prefix          NVARCHAR(MAX),
    seller_city                     NVARCHAR(MAX),
    seller_state                    NVARCHAR(MAX)
);

-- 8. Geolocation
CREATE TABLE raw.geolocation (
    geolocation_zip_code_prefix     NVARCHAR(MAX),
    geolocation_lat                 NVARCHAR(MAX),
    geolocation_lng                 NVARCHAR(MAX),
    geolocation_city                NVARCHAR(MAX),
    geolocation_state               NVARCHAR(MAX)
);

-- 9. Product Category Name Translation
CREATE TABLE raw.category_translation (
    product_category_name           NVARCHAR(MAX),
    product_category_name_english   NVARCHAR(MAX)
);
GO