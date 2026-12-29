USE OlistSQLproject;
GO

-- Clear tables before loading (prevents duplicate rows if re-run)
TRUNCATE TABLE raw.orders;
TRUNCATE TABLE raw.customers;
TRUNCATE TABLE raw.order_items;
TRUNCATE TABLE raw.order_payments;
TRUNCATE TABLE raw.order_reviews;
TRUNCATE TABLE raw.products;
TRUNCATE TABLE raw.sellers;
TRUNCATE TABLE raw.geolocation;
TRUNCATE TABLE raw.category_translation;
GO

-- 1. Orders
BULK INSERT raw.orders
FROM 'C:\SQL Project\Raw Data\olist_orders_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 2. Customers
BULK INSERT raw.customers
FROM 'C:\SQL Project\Raw Data\olist_customers_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 3. Order Items
BULK INSERT raw.order_items
FROM 'C:\SQL Project\Raw Data\olist_order_items_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 4. Order Payments
BULK INSERT raw.order_payments
FROM 'C:\SQL Project\Raw Data\olist_order_payments_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 5. Order Reviews
BULK INSERT raw.order_reviews
FROM 'C:\SQL Project\Raw Data\olist_order_reviews_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', CODEPAGE = '65001', TABLOCK);
GO

-- 6. Products
BULK INSERT raw.products
FROM 'C:\SQL Project\Raw Data\olist_products_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 7. Sellers
BULK INSERT raw.sellers
FROM 'C:\SQL Project\Raw Data\olist_sellers_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 8. Geolocation
BULK INSERT raw.geolocation
FROM 'C:\SQL Project\Raw Data\olist_geolocation_dataset.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', ROWTERMINATOR = '0x0a', CODEPAGE = '65001', TABLOCK);
GO

-- 9. Product Category Name Translation
BULK INSERT raw.category_translation
FROM 'C:\SQL Project\Raw Data\product_category_name_translation.csv'
WITH (FORMAT = 'CSV', FIRSTROW = 2, FIELDQUOTE = '"', CODEPAGE = '65001', TABLOCK);
GO

-- Verify row counts
SELECT 'orders' AS table_name, COUNT(*) AS row_count FROM raw.orders
UNION ALL SELECT 'customers', COUNT(*) FROM raw.customers
UNION ALL SELECT 'order_items', COUNT(*) FROM raw.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM raw.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM raw.order_reviews
UNION ALL SELECT 'products', COUNT(*) FROM raw.products
UNION ALL SELECT 'sellers', COUNT(*) FROM raw.sellers
UNION ALL SELECT 'geolocation', COUNT(*) FROM raw.geolocation
UNION ALL SELECT 'category_translation', COUNT(*) FROM raw.category_translation;
GO