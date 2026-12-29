-- 01_schema.sql
CREATE DATABASE IF NOT EXISTS olist_ecommerce;
USE olist_ecommerce;

-- 1.Create Staging Tables
-- Staging 1: Customers
DROP TABLE IF EXISTS customers_stg;
CREATE TABLE customers_stg (
    customer_id VARCHAR(100),
    customer_unique_id VARCHAR(100),
    customer_zip_code_prefix VARCHAR(50),
    customer_city VARCHAR(100),
    customer_state VARCHAR(50)
);

-- Staging 2: Orders
DROP TABLE IF EXISTS orders_stg;
CREATE TABLE orders_stg (
    order_id VARCHAR(100),
    customer_id VARCHAR(100),
    order_status VARCHAR(50),
    order_purchase_timestamp VARCHAR(50),
    order_approved_at VARCHAR(50),
    order_delivered_carrier_date VARCHAR(50),
    order_delivered_customer_date VARCHAR(50),
    order_estimated_delivery_date VARCHAR(50)
);

-- Staging 3: Order Items
DROP TABLE IF EXISTS order_items_stg;
CREATE TABLE order_items_stg (
    order_id VARCHAR(100),
    order_item_id VARCHAR(50),
    product_id VARCHAR(100),
    seller_id VARCHAR(100),
    shipping_limit_date VARCHAR(50),
    price VARCHAR(50),
    freight_value VARCHAR(50)
);

-- Staging 4: Order Payments
DROP TABLE IF EXISTS order_payments_stg;
CREATE TABLE order_payments_stg (
    order_id VARCHAR(100),
    payment_sequential VARCHAR(50),
    payment_type VARCHAR(50),
    payment_installments VARCHAR(50),
    payment_value VARCHAR(50)
);

-- Staging 5: Order Reviews
DROP TABLE IF EXISTS order_reviews_stg;
CREATE TABLE order_reviews_stg (
    review_id VARCHAR(100),
    order_id VARCHAR(100),
    review_score VARCHAR(50),
    review_comment_title TEXT,
    review_comment_message TEXT,
    review_creation_date VARCHAR(50),
    review_answer_timestamp VARCHAR(50)
);

-- Staging 6: Products
DROP TABLE IF EXISTS products_stg;
CREATE TABLE products_stg (
    product_id VARCHAR(100),
    product_category_name VARCHAR(100),
    product_name_lenght VARCHAR(50),
    product_description_lenght VARCHAR(50),
    product_photos_qty VARCHAR(50),
    product_weight_g VARCHAR(50),
    product_length_cm VARCHAR(50),
    product_height_cm VARCHAR(50),
    product_width_cm VARCHAR(50)
);

-- Staging 7: Sellers
DROP TABLE IF EXISTS sellers_stg;
CREATE TABLE sellers_stg (
    seller_id VARCHAR(100),
    seller_zip_code_prefix VARCHAR(50),
    seller_city VARCHAR(100),
    seller_state VARCHAR(50)
);

-- Staging 8: Product Category Name Translation
DROP TABLE IF EXISTS category_translation_stg;
CREATE TABLE category_translation_stg (
    product_category_name VARCHAR(100),
    product_category_name_english VARCHAR(100)
);

-- Staging 9: Geolocation
DROP TABLE IF EXISTS geolocation_stg;
CREATE TABLE geolocation_stg (
    geolocation_zip_code_prefix VARCHAR(50),
    geolocation_lat VARCHAR(50),
    geolocation_lng VARCHAR(50),
    geolocation_city VARCHAR(100),
    geolocation_state VARCHAR(50)
);

-- 2.Load Data with LOAD DATA LOCAL INFILE

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_customers_dataset.csv"
INTO TABLE customers_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_orders_dataset.csv"
INTO TABLE orders_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_order_items_dataset.csv"
INTO TABLE order_items_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_order_payments_dataset.csv"
INTO TABLE order_payments_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_order_reviews_dataset.csv"
INTO TABLE order_reviews_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
ESCAPED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_products_dataset.csv"
INTO TABLE products_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_sellers_dataset.csv"
INTO TABLE sellers_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/product_category_name_translation.csv"
INTO TABLE category_translation_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

LOAD DATA LOCAL INFILE "C:/Users/ASUS/Downloads/DataAnalyticsProjrectIdeas-main/07_Ecommerce_Business_SQL/data/olist_geolocation_dataset.csv"
INTO TABLE geolocation_stg
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS;

SELECT 'customers_stg' AS table_name, COUNT(*) AS total_rows FROM customers_stg
UNION ALL
SELECT 'orders_stg', COUNT(*) FROM orders_stg
UNION ALL
SELECT 'order_items_stg', COUNT(*) FROM order_items_stg
UNION ALL
SELECT 'order_payments_stg', COUNT(*) FROM order_payments_stg
UNION ALL
SELECT 'order_reviews_stg', COUNT(*) FROM order_reviews_stg
UNION ALL
SELECT 'products_stg', COUNT(*) FROM products_stg
UNION ALL
SELECT 'sellers_stg', COUNT(*) FROM sellers_stg
UNION ALL
SELECT 'category_translation_stg', COUNT(*) FROM category_translation_stg
UNION ALL
SELECT 'geolocation_stg', COUNT(*) FROM geolocation_stg;

-- Expected Row Count :
-- customers_stg            - 99,441 Rows
-- orders_stg               - 99,441 Rows
-- order_items_stg          - 112,650 Rows
-- order_payments_stg       - 103,886 Rows
-- order_reviews_stg        - 99,224 Rows
-- products_stg             - 32,951 Rows
-- sellers_stg              - 3,095 Rows
-- category_translation_stg - 71 Rows
-- geolocation_stg          - 1,000,163 Rows