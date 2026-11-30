-- MySQL 8.0+  |  Star schema for the Olist e-commerce project
-- Staging tables (stg_*) are created by 02_etl_load_staging.py. This file creates the warehouse tables.
CREATE DATABASE IF NOT EXISTS olist_dw;
USE olist_dw;

SET FOREIGN_KEY_CHECKS = 0;
DROP TABLE IF EXISTS fact_order_items;
DROP TABLE IF EXISTS fact_orders;
DROP TABLE IF EXISTS dim_date;
DROP TABLE IF EXISTS dim_customer;
DROP TABLE IF EXISTS dim_product;
DROP TABLE IF EXISTS dim_seller;
SET FOREIGN_KEY_CHECKS = 1;

CREATE TABLE dim_date (
    date_key         INT PRIMARY KEY,           -- yyyymmdd
    full_date        DATE NOT NULL UNIQUE,
    cal_year         SMALLINT NOT NULL,
    cal_quarter      TINYINT  NOT NULL,
    cal_month        TINYINT  NOT NULL,
    month_name       VARCHAR(10) NOT NULL,
    year_month_label CHAR(7)  NOT NULL,         -- e.g. 2017-11
    day_name         VARCHAR(10) NOT NULL,
    is_weekend       TINYINT  NOT NULL
);

CREATE TABLE dim_customer (
    customer_id        VARCHAR(32) PRIMARY KEY, -- one per order in Olist
    customer_unique_id VARCHAR(32) NOT NULL,    -- the real person
    zip_prefix         INT,
    city               VARCHAR(60),
    state              CHAR(2),
    INDEX idx_unique (customer_unique_id)
);

CREATE TABLE dim_seller (
    seller_id  VARCHAR(32) PRIMARY KEY,
    zip_prefix INT,
    city       VARCHAR(60),
    state      CHAR(2)
);

CREATE TABLE dim_product (
    product_id  VARCHAR(32) PRIMARY KEY,
    category_pt VARCHAR(80),
    category_en VARCHAR(80) NOT NULL,           -- 'unknown' when missing
    weight_g    DECIMAL(10,2),
    length_cm   DECIMAL(10,2),
    height_cm   DECIMAL(10,2),
    width_cm    DECIMAL(10,2),
    photos_qty  INT,
    INDEX idx_cat (category_en)
);

CREATE TABLE fact_orders (
    order_id          VARCHAR(32) PRIMARY KEY,
    customer_id       VARCHAR(32) NOT NULL,
    order_status      VARCHAR(20) NOT NULL,
    purchase_ts       DATETIME NOT NULL,
    approved_ts       DATETIME NULL,
    carrier_ts        DATETIME NULL,
    delivered_ts      DATETIME NULL,
    estimated_ts      DATETIME NULL,
    purchase_date_key INT NOT NULL,
    delivered_date_key INT NULL,
    items_count       INT NOT NULL,
    items_revenue     DECIMAL(12,2) NOT NULL,   -- sum of item prices (no freight)
    freight_total     DECIMAL(12,2) NOT NULL,
    payment_total     DECIMAL(12,2) NULL,
    review_score      DECIMAL(3,2) NULL,        -- average if an order has several reviews
    delivery_days     INT NULL,                 -- purchase -> delivered (delivered orders only)
    delay_days        INT NULL,                 -- delivered date minus estimated date (>0 = late)
    is_late           TINYINT NULL,
    INDEX idx_status (order_status),
    INDEX idx_purchase (purchase_date_key),
    FOREIGN KEY (customer_id)        REFERENCES dim_customer(customer_id),
    FOREIGN KEY (purchase_date_key)  REFERENCES dim_date(date_key)
);

CREATE TABLE fact_order_items (
    order_id          VARCHAR(32) NOT NULL,
    order_item_id     INT NOT NULL,
    product_id        VARCHAR(32) NOT NULL,
    seller_id         VARCHAR(32) NOT NULL,
    purchase_date_key INT NOT NULL,
    shipping_limit_ts DATETIME NULL,
    price             DECIMAL(10,2) NOT NULL,
    freight_value     DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (order_id, order_item_id),
    INDEX idx_product (product_id),
    INDEX idx_seller (seller_id),
    FOREIGN KEY (order_id)   REFERENCES fact_orders(order_id),
    FOREIGN KEY (product_id) REFERENCES dim_product(product_id),
    FOREIGN KEY (seller_id)  REFERENCES dim_seller(seller_id)
);
