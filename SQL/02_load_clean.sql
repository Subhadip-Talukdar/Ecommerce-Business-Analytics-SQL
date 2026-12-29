-- 02_load_clean
-- 1. Customers Table
DROP TABLE IF EXISTS customers;
CREATE TABLE customers AS
SELECT 
    CAST(TRIM(customer_id) AS CHAR(32)) AS customer_id,
    CAST(TRIM(customer_unique_id) AS CHAR(32)) AS customer_unique_id,
    CAST(customer_zip_code_prefix AS UNSIGNED) AS customer_zip_code_prefix,
    TRIM(customer_city) AS customer_city,
    TRIM(customer_state) AS customer_state
FROM customers_stg;

ALTER TABLE customers ADD PRIMARY KEY (customer_id);
CREATE INDEX idx_customers_unique_id ON customers (customer_unique_id);

-- 2. Orders Table
DROP TABLE IF EXISTS orders;
CREATE TABLE orders AS
SELECT 
    CAST(TRIM(order_id) AS CHAR(32)) AS order_id,
    CAST(TRIM(customer_id) AS CHAR(32)) AS customer_id,
    TRIM(order_status) AS order_status,
    STR_TO_DATE(TRIM(order_purchase_timestamp), '%Y-%m-%d %H:%i:%s') AS order_purchase_timestamp,
    STR_TO_DATE(NULLIF(TRIM(order_approved_at), ''), '%Y-%m-%d %H:%i:%s') AS order_approved_at,
    STR_TO_DATE(NULLIF(TRIM(order_delivered_carrier_date), ''), '%Y-%m-%d %H:%i:%s') AS order_delivered_carrier_date,
    STR_TO_DATE(NULLIF(TRIM(order_delivered_customer_date), ''), '%Y-%m-%d %H:%i:%s') AS order_delivered_customer_date,
    STR_TO_DATE(TRIM(order_estimated_delivery_date), '%Y-%m-%d %H:%i:%s') AS order_estimated_delivery_date
FROM orders_stg;

ALTER TABLE orders ADD PRIMARY KEY (order_id);
CREATE INDEX idx_orders_customer_id ON orders (customer_id);
CREATE INDEX idx_orders_purchase_ts ON orders (order_purchase_timestamp);
CREATE INDEX idx_orders_status ON orders (order_status);

-- 3. Order Items Table
DROP TABLE IF EXISTS order_items;
CREATE TABLE order_items AS
SELECT 
    CAST(TRIM(order_id) AS CHAR(32)) AS order_id,
    CAST(order_item_id AS UNSIGNED) AS order_item_id,
    CAST(TRIM(product_id) AS CHAR(32)) AS product_id,
    CAST(TRIM(seller_id) AS CHAR(32)) AS seller_id,
    STR_TO_DATE(TRIM(shipping_limit_date), '%Y-%m-%d %H:%i:%s') AS shipping_limit_date,
    CAST(price AS DECIMAL(10,2)) AS price,
    CAST(freight_value AS DECIMAL(10,2)) AS freight_value
FROM order_items_stg;

ALTER TABLE order_items ADD PRIMARY KEY (order_id, order_item_id);
CREATE INDEX idx_items_product_id ON order_items (product_id);
CREATE INDEX idx_items_seller_id ON order_items (seller_id);
CREATE INDEX idx_items_order_id ON order_items (order_id);

-- 4. Order Payments Table
DROP TABLE IF EXISTS order_payments;
CREATE TABLE order_payments AS
SELECT 
    CAST(TRIM(order_id) AS CHAR(32)) AS order_id,
    CAST(payment_sequential AS UNSIGNED) AS payment_sequential,
    TRIM(payment_type) AS payment_type,
    CAST(payment_installments AS UNSIGNED) AS payment_installments,
    CAST(payment_value AS DECIMAL(10,2)) AS payment_value
FROM order_payments_stg;

ALTER TABLE order_payments ADD PRIMARY KEY (order_id, payment_sequential);
CREATE INDEX idx_payments_order_id ON order_payments (order_id);

-- 5. Order Reviews Table
DROP TABLE IF EXISTS order_reviews_raw;
CREATE TABLE order_reviews_raw AS
SELECT 
    CAST(TRIM(review_id) AS CHAR(32)) AS review_id,
    CAST(TRIM(order_id) AS CHAR(32)) AS order_id,
    CAST(review_score AS UNSIGNED) AS review_score,
    NULLIF(TRIM(review_comment_title), '') AS review_comment_title,
    NULLIF(TRIM(review_comment_message), '') AS review_comment_message,
    STR_TO_DATE(TRIM(review_creation_date), '%Y-%m-%d %H:%i:%s') AS review_creation_date,
    STR_TO_DATE(TRIM(review_answer_timestamp), '%Y-%m-%d %H:%i:%s') AS review_answer_timestamp
FROM order_reviews_stg;

CREATE INDEX idx_reviews_raw_order_id ON order_reviews_raw (order_id);

-- 6. Products Table
DROP TABLE IF EXISTS products;
CREATE TABLE products AS
SELECT 
    CAST(TRIM(product_id) AS CHAR(32)) AS product_id,
    NULLIF(TRIM(product_category_name), '') AS product_category_name,
    CAST(NULLIF(TRIM(product_name_lenght), '') AS UNSIGNED) AS product_name_lenght,
    CAST(NULLIF(TRIM(product_description_lenght), '') AS UNSIGNED) AS product_description_lenght,
    CAST(NULLIF(TRIM(product_photos_qty), '') AS UNSIGNED) AS product_photos_qty,
    CAST(NULLIF(TRIM(product_weight_g), '') AS UNSIGNED) AS product_weight_g,
    CAST(NULLIF(TRIM(product_length_cm), '') AS UNSIGNED) AS product_length_cm,
    CAST(NULLIF(TRIM(product_height_cm), '') AS UNSIGNED) AS product_height_cm,
    CAST(NULLIF(TRIM(product_width_cm), '') AS UNSIGNED) AS product_width_cm
FROM products_stg;

ALTER TABLE products ADD PRIMARY KEY (product_id);

-- 7. Sellers Table
DROP TABLE IF EXISTS sellers;
CREATE TABLE sellers AS
SELECT 
    CAST(TRIM(seller_id) AS CHAR(32)) AS seller_id,
    CAST(seller_zip_code_prefix AS UNSIGNED) AS seller_zip_code_prefix,
    TRIM(seller_city) AS seller_city,
    TRIM(seller_state) AS seller_state
FROM sellers_stg;

ALTER TABLE sellers ADD PRIMARY KEY (seller_id);

-- 8. Product Category Name Translation Table
DROP TABLE IF EXISTS category_translation;
CREATE TABLE category_translation AS
SELECT 
    TRIM(product_category_name) AS product_category_name,
    TRIM(product_category_name_english) AS product_category_name_english
FROM category_translation_stg;

ALTER TABLE category_translation ADD PRIMARY KEY (product_category_name);

-- 9. Geolocation Table
DROP TABLE IF EXISTS raw_geolocation;
CREATE TABLE raw_geolocation AS
SELECT 
    CAST(geolocation_zip_code_prefix AS UNSIGNED) AS geolocation_zip_code_prefix,
    CAST(geolocation_lat AS DECIMAL(10,6)) AS geolocation_lat,
    CAST(geolocation_lng AS DECIMAL(10,6)) AS geolocation_lng,
    TRIM(geolocation_city) AS geolocation_city,
    TRIM(geolocation_state) AS geolocation_state
FROM geolocation_stg;

CREATE INDEX idx_raw_geo_zip ON raw_geolocation (geolocation_zip_code_prefix);

-- Issue 1: Timestamps arrive as text
-- Action: Handled during table load via STR_TO_DATE() in orders,
-- order_items, and order_reviews_raw.

-- Issue 2: Geolocation is gzipped
-- Action: Handled by loading the uncompressed CSV into raw_geolocation.

-- Issue 3: customer_id is per order, not per person
SELECT 
    COUNT(DISTINCT customer_id) AS total_customer,        		   
    COUNT(DISTINCT customer_unique_id) AS actual_unique_customers
FROM customers;

-- Issue 4: 610 products have no category
SET SQL_SAFE_UPDATES = 0;
UPDATE products
SET product_category_name = 'unknown'
WHERE product_category_name IS NULL
   OR TRIM(product_category_name) = '';
SET SQL_SAFE_UPDATES = 1;

-- Issue 5: Category names in Portuguese
ALTER TABLE products
ADD COLUMN product_category_name_english VARCHAR(100) AFTER product_category_name;

SET SQL_SAFE_UPDATES = 0;
UPDATE products p
LEFT JOIN category_translation ct
    ON LOWER(TRIM(p.product_category_name)) = LOWER(TRIM(ct.product_category_name))
SET p.product_category_name_english = COALESCE(ct.product_category_name_english, p.product_category_name);
SET SQL_SAFE_UPDATES = 1;

-- Issue 6: Misspelt columns in products (lenght -> length)
ALTER TABLE products
    RENAME COLUMN product_name_lenght TO product_name_length,
    RENAME COLUMN product_description_lenght TO product_description_length;

-- Issue 7: Undelivered orders have NULL delivery dates (~3%)
-- Filter standard for delivery queries:
-- WHERE order_status = 'delivered' AND order_delivered_customer_date IS NOT NULL
CREATE INDEX idx_orders_status_delivered ON orders (order_status, order_delivered_customer_date);

-- Issue 8: Multiple reviews per order (deduplicate to latest review per order_id)
DROP TABLE IF EXISTS order_reviews;
CREATE TABLE order_reviews AS
WITH ranked_reviews AS (
    SELECT
        review_id,
        order_id,
        review_score,
        review_comment_title,
        review_comment_message,
        review_creation_date,
        review_answer_timestamp,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY review_answer_timestamp DESC, review_id DESC
        ) AS rn
    FROM order_reviews_raw
)
SELECT
    review_id,
    order_id,
    review_score,
    review_comment_title,
    review_comment_message,
    review_creation_date,
    review_answer_timestamp
FROM ranked_reviews
WHERE rn = 1;

ALTER TABLE order_reviews ADD PRIMARY KEY (order_id);
CREATE INDEX idx_reviews_score ON order_reviews (review_score);
DROP TABLE IF EXISTS order_reviews_raw;

-- Issue 9: Fan-out (items x payments multiplies rows)
-- order_items and order_payments to order_id in separate CTEs before joining.
WITH item_totals AS (
    SELECT
        order_id,
        COUNT(order_item_id) AS item_count,
        ROUND(SUM(price), 2) AS total_item_value,
        ROUND(SUM(freight_value), 2) AS total_freight_value
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        ROUND(SUM(payment_value), 2) AS total_payment_value
    FROM order_payments
    GROUP BY order_id
)
SELECT
    o.order_id,
    COALESCE(i.item_count, 0) AS item_count,
    COALESCE(i.total_item_value, 0.00) AS total_item_value,
    COALESCE(i.total_freight_value, 0.00) AS total_freight_value,
    COALESCE(p.total_payment_value, 0.00) AS total_payment_value
FROM orders o
LEFT JOIN item_totals i ON o.order_id = i.order_id
LEFT JOIN payment_totals p ON o.order_id = p.order_id
LIMIT 10;

-- Issue 10: Geolocation has 261,831 duplicate rows
DROP TABLE IF EXISTS geo_zip;
CREATE TABLE geo_zip AS
SELECT
    geolocation_zip_code_prefix,
    ROUND(AVG(geolocation_lat), 6) AS geolocation_lat,
    ROUND(AVG(geolocation_lng), 6) AS geolocation_lng,
    LOWER(MAX(geolocation_city)) AS geolocation_city,
    UPPER(MAX(geolocation_state)) AS geolocation_state
FROM raw_geolocation
GROUP BY geolocation_zip_code_prefix;

ALTER TABLE geo_zip
ADD PRIMARY KEY (geolocation_zip_code_prefix);
DROP TABLE IF EXISTS raw_geolocation;

-- Issue 11: Reviews free text mostly empty (convert blank strings to NULL)
SET SQL_SAFE_UPDATES = 0;

UPDATE order_reviews
SET review_comment_title = NULLIF(TRIM(review_comment_title), ''),
    review_comment_message = NULLIF(TRIM(review_comment_message), '');

SET SQL_SAFE_UPDATES = 1;

-- Cleaning Checks (Issues 1–11)
-- CHECK 1 (Issue 1): Date Formats & Date Range
-- Expected: Min = 2016-09-04, Max = 2018-10-17
SELECT
    MIN(order_purchase_timestamp) AS min_purchase_date,
    MAX(order_purchase_timestamp) AS max_purchase_date
FROM orders;

-- CHECK 2 (Issue 2): Geolocation Load Check (Uncompressed CSV)
-- Expected: 1,000,163 raw rows loaded
SELECT
    COUNT(*) AS raw_geolocation_rows
FROM geolocation_stg;

-- CHECK 3 (Issue 3): Customer ID vs. Unique Customer Check
-- Expected: 99,441 order-level IDs, 96,096 actual unique customers
SELECT
    COUNT(DISTINCT customer_id) AS total_customer_ids,
    COUNT(DISTINCT customer_unique_id) AS actual_unique_customers
FROM customers;

-- CHECK 4 (Issue 4): Unknown / Null Categories Check
-- Expected: unknown_pt = 610, remaining NULLs = 0
SELECT
    SUM(product_category_name = 'unknown') AS unknown_pt_categories,
    SUM(product_category_name IS NULL) AS remaining_null_pt
FROM products;

-- CHECK 5 (Issue 5): Category Translation Check
-- Expected: unknown_en = 610, remaining NULLs = 0
SELECT
    SUM(product_category_name_english = 'unknown') AS unknown_en_categories,
    SUM(product_category_name_english IS NULL) AS remaining_null_en
FROM products;

-- CHECK 6 (Issue 6): Renamed Columns Check in Products
-- Expected: Valid min/max lengths returned with product_name_length & product_description_length
SELECT
    MIN(product_name_length) AS min_name_len,
    MAX(product_name_length) AS max_name_len,
    MIN(product_description_length) AS min_desc_len,
    MAX(product_description_length) AS max_desc_len
FROM products;

-- CHECK 7 (Issue 7): Undelivered Orders & NULL Delivery Dates
-- Expected: ~3% undelivered with NULL order_delivered_customer_date
SELECT
    order_status,
    COUNT(*) AS total_orders,
    SUM(order_delivered_customer_date IS NULL) AS null_delivery_dates
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- CHECK 8 (Issue 8): Review Deduplication Check
-- Expected: 99,224 raw -> 98,673 clean (~551 duplicates removed)
SELECT
    (SELECT COUNT(*) FROM order_reviews_stg) AS raw_row_count,
    (SELECT COUNT(*) FROM order_reviews) AS clean_row_count,
    (SELECT COUNT(*) FROM order_reviews_stg) - (SELECT COUNT(*) FROM order_reviews) AS duplicates_removed;

-- CHECK 9 (Issue 9): Fan-Out Prevention Check (CTEs on orders)
-- Expected: joined_row_count = orders_row_count (99,441)
WITH item_totals AS (
    SELECT order_id, SUM(price) AS total_item_value
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT order_id, SUM(payment_value) AS total_payment_value
    FROM order_payments
    GROUP BY order_id
)
SELECT
    (SELECT COUNT(*) FROM orders) AS orders_row_count,
    COUNT(*) AS joined_row_count
FROM orders o
LEFT JOIN item_totals i ON o.order_id = i.order_id
LEFT JOIN payment_totals p ON o.order_id = p.order_id;

-- CHECK 10 (Issue 10): Geolocation Aggregation & Duplicate Check
-- Expected: 1,000,163 raw -> ~19,015 unique zip prefixes
SELECT
    'geo_zip' AS table_name,
    (SELECT COUNT(*) FROM geolocation_stg) AS raw_rows,
    (SELECT COUNT(*) FROM geolocation_stg) - (
        SELECT COUNT(*) FROM (
            SELECT DISTINCT
                geolocation_zip_code_prefix,
                geolocation_lat,
                geolocation_lng,
                geolocation_city,
                geolocation_state
            FROM geolocation_stg
        ) AS d
    ) AS exact_duplicate_rows,
    (SELECT COUNT(*) FROM geo_zip) AS unique_zip_prefixes,
    (SELECT COUNT(*) FROM geolocation_stg) - (SELECT COUNT(*) FROM geo_zip) AS rows_collapsed;

-- CHECK 11 (Issue 11): Free-Text NULLs Check in Reviews
-- Expected: ~88% missing titles, ~59% missing messages
SELECT
    COUNT(*) AS total_reviews,
    SUM(review_comment_title IS NULL) AS null_titles,
    ROUND(SUM(review_comment_title IS NULL) * 100.0 / COUNT(*), 2) AS null_title_pct,
    SUM(review_comment_message IS NULL) AS null_messages,
    ROUND(SUM(review_comment_message IS NULL) * 100.0 / COUNT(*), 2) AS null_message_pct
FROM order_reviews;