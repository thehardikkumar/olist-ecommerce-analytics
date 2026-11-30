-- MySQL 8.0+ | Builds dimensions and facts from the staging tables.
-- Run AFTER 01_schema.sql and 02_etl_load_staging.py.
USE olist_dw;
SET SESSION cte_max_recursion_depth = 2000;

SET FOREIGN_KEY_CHECKS = 0;
TRUNCATE TABLE fact_order_items;
TRUNCATE TABLE fact_orders;
TRUNCATE TABLE dim_date;
TRUNCATE TABLE dim_customer;
TRUNCATE TABLE dim_seller;
TRUNCATE TABLE dim_product;
SET FOREIGN_KEY_CHECKS = 1;

-- 1) Date dimension (2016-01-01 to 2018-12-31, covers the whole dataset)
INSERT INTO dim_date (date_key, full_date, cal_year, cal_quarter, cal_month, month_name, year_month_label, day_name, is_weekend)
WITH RECURSIVE d AS (
    SELECT DATE('2016-01-01') AS dt
    UNION ALL
    SELECT dt + INTERVAL 1 DAY FROM d WHERE dt < DATE('2018-12-31')
)
SELECT CAST(DATE_FORMAT(dt, '%Y%m%d') AS UNSIGNED), dt, YEAR(dt), QUARTER(dt), MONTH(dt),
       MONTHNAME(dt), DATE_FORMAT(dt, '%Y-%m'), DAYNAME(dt), IF(WEEKDAY(dt) >= 5, 1, 0)
FROM d;

-- 2) Customer, seller dimensions
INSERT INTO dim_customer (customer_id, customer_unique_id, zip_prefix, city, state)
SELECT customer_id, customer_unique_id, customer_zip_code_prefix, customer_city, customer_state
FROM stg_customers;

INSERT INTO dim_seller (seller_id, zip_prefix, city, state)
SELECT seller_id, seller_zip_code_prefix, seller_city, seller_state
FROM stg_sellers;

-- 3) Product dimension: English category name; 'unknown' when category is missing
INSERT INTO dim_product (product_id, category_pt, category_en, weight_g, length_cm, height_cm, width_cm, photos_qty)
SELECT p.product_id, p.product_category_name,
       COALESCE(t.product_category_name_english, p.product_category_name, 'unknown'),
       p.product_weight_g, p.product_length_cm, p.product_height_cm, p.product_width_cm, p.product_photos_qty
FROM stg_products p
LEFT JOIN stg_category_translation t ON t.product_category_name = p.product_category_name;

-- 4) fact_orders: one row per order, with delivery metrics.
--    Items, payments and reviews are pre-aggregated to one row per order so joins cannot duplicate rows.
INSERT INTO fact_orders (order_id, customer_id, order_status, purchase_ts, approved_ts, carrier_ts, delivered_ts, estimated_ts,
                         purchase_date_key, delivered_date_key, items_count, items_revenue, freight_total, payment_total,
                         review_score, delivery_days, delay_days, is_late)
SELECT o.order_id, o.customer_id, o.order_status,
       o.order_purchase_timestamp, o.order_approved_at, o.order_delivered_carrier_date,
       o.order_delivered_customer_date, o.order_estimated_delivery_date,
       CAST(DATE_FORMAT(o.order_purchase_timestamp, '%Y%m%d') AS UNSIGNED),
       CASE WHEN o.order_delivered_customer_date IS NULL THEN NULL
            ELSE CAST(DATE_FORMAT(o.order_delivered_customer_date, '%Y%m%d') AS UNSIGNED) END,
       COALESCE(i.items_count, 0), COALESCE(i.items_revenue, 0), COALESCE(i.freight_total, 0),
       pay.payment_total, r.review_score,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp) END,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN DATEDIFF(o.order_delivered_customer_date, o.order_estimated_delivery_date) END,
       CASE WHEN o.order_status = 'delivered' AND o.order_delivered_customer_date IS NOT NULL
            THEN IF(DATEDIFF(o.order_delivered_customer_date, o.order_estimated_delivery_date) > 0, 1, 0) END
FROM stg_orders o
JOIN dim_customer c ON c.customer_id = o.customer_id
LEFT JOIN (SELECT order_id, COUNT(*) AS items_count, SUM(price) AS items_revenue, SUM(freight_value) AS freight_total
           FROM stg_order_items GROUP BY order_id) i ON i.order_id = o.order_id
LEFT JOIN (SELECT order_id, SUM(payment_value) AS payment_total
           FROM stg_order_payments GROUP BY order_id) pay ON pay.order_id = o.order_id
LEFT JOIN (SELECT order_id, ROUND(AVG(review_score), 2) AS review_score
           FROM stg_order_reviews GROUP BY order_id) r ON r.order_id = o.order_id;

-- 5) fact_order_items: one row per item (inner joins keep only rows with valid keys)
INSERT INTO fact_order_items (order_id, order_item_id, product_id, seller_id, purchase_date_key, shipping_limit_ts, price, freight_value)
SELECT i.order_id, i.order_item_id, i.product_id, i.seller_id, o.purchase_date_key, i.shipping_limit_date, i.price, i.freight_value
FROM stg_order_items i
JOIN fact_orders o ON o.order_id = i.order_id
JOIN dim_product p ON p.product_id = i.product_id
JOIN dim_seller  s ON s.seller_id  = i.seller_id;

-- 6) Reconciliation: staging vs warehouse row counts (every pair should match)
SELECT 'orders'      AS entity, (SELECT COUNT(*) FROM stg_orders)      AS staging_rows, (SELECT COUNT(*) FROM fact_orders)      AS warehouse_rows
UNION ALL SELECT 'order_items', (SELECT COUNT(*) FROM stg_order_items), (SELECT COUNT(*) FROM fact_order_items)
UNION ALL SELECT 'customers',   (SELECT COUNT(*) FROM stg_customers),   (SELECT COUNT(*) FROM dim_customer)
UNION ALL SELECT 'sellers',     (SELECT COUNT(*) FROM stg_sellers),     (SELECT COUNT(*) FROM dim_seller)
UNION ALL SELECT 'products',    (SELECT COUNT(*) FROM stg_products),    (SELECT COUNT(*) FROM dim_product);
