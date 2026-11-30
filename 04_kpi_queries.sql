-- MySQL 8.0+ | KPI queries. Run them one at a time (select a query, then Ctrl+Enter).
-- Revenue = sum of item prices (freight excluded) for orders that are not canceled/unavailable.
-- Delivery metrics use delivered orders that have a delivered date.
USE olist_dw;

-- Q1. Monthly orders, revenue and average order value
SELECT d.year_month_label AS month, COUNT(*) AS orders,
       ROUND(SUM(o.items_revenue), 2) AS revenue,
       ROUND(SUM(o.items_revenue) / COUNT(*), 2) AS avg_order_value
FROM fact_orders o
JOIN dim_date d ON d.date_key = o.purchase_date_key
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY d.year_month_label
ORDER BY d.year_month_label;

-- Q2. Month-over-month revenue growth (window function LAG)
WITH m AS (
    SELECT d.year_month_label AS month, SUM(o.items_revenue) AS revenue
    FROM fact_orders o JOIN dim_date d ON d.date_key = o.purchase_date_key
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY d.year_month_label
)
SELECT month, ROUND(revenue, 2) AS revenue,
       ROUND(LAG(revenue) OVER (ORDER BY month), 2) AS prev_month_revenue,
       ROUND(100 * (revenue - LAG(revenue) OVER (ORDER BY month)) / LAG(revenue) OVER (ORDER BY month), 1) AS mom_growth_pct
FROM m
ORDER BY month;

-- Q3. On-time delivery % and average delivery days by month
SELECT d.year_month_label AS month, COUNT(*) AS delivered_orders,
       ROUND(100 * AVG(1 - o.is_late), 1) AS on_time_pct,
       ROUND(AVG(o.delivery_days), 1) AS avg_delivery_days
FROM fact_orders o
JOIN dim_date d ON d.date_key = o.purchase_date_key
WHERE o.order_status = 'delivered' AND o.delivered_ts IS NOT NULL
GROUP BY d.year_month_label
ORDER BY d.year_month_label;

-- Q4. Does late delivery hurt review scores? (late vs on time)
SELECT CASE WHEN o.is_late = 1 THEN 'Late' ELSE 'On time' END AS delivery,
       COUNT(*) AS orders, ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM fact_orders o
WHERE o.order_status = 'delivered' AND o.delivered_ts IS NOT NULL AND o.review_score IS NOT NULL
GROUP BY o.is_late;

-- Q5. Review score by how late the order was
SELECT CASE WHEN o.delay_days <= 0 THEN '1. On time or early'
            WHEN o.delay_days <= 3 THEN '2. 1-3 days late'
            WHEN o.delay_days <= 7 THEN '3. 4-7 days late'
            ELSE '4. More than 7 days late' END AS delay_bucket,
       COUNT(*) AS orders, ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM fact_orders o
WHERE o.order_status = 'delivered' AND o.delivered_ts IS NOT NULL AND o.review_score IS NOT NULL
GROUP BY delay_bucket
ORDER BY delay_bucket;

-- Q6. Top 10 categories: revenue, share and cumulative share (window functions)
WITH cat AS (
    SELECT p.category_en, SUM(i.price) AS revenue
    FROM fact_order_items i
    JOIN fact_orders o ON o.order_id = i.order_id
    JOIN dim_product p ON p.product_id = i.product_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY p.category_en
)
SELECT RANK() OVER (ORDER BY revenue DESC) AS rnk, category_en, ROUND(revenue, 2) AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 1) AS share_pct,
       ROUND(100 * SUM(revenue) OVER (ORDER BY revenue DESC) / SUM(revenue) OVER (), 1) AS cumulative_share_pct
FROM cat
ORDER BY revenue DESC
LIMIT 10;

-- Q7. Repeat customers (customer_unique_id is the real person; customer_id changes per order)
WITH c AS (
    SELECT cu.customer_unique_id, COUNT(DISTINCT o.order_id) AS orders
    FROM fact_orders o
    JOIN dim_customer cu ON cu.customer_id = o.customer_id
    WHERE o.order_status = 'delivered'
    GROUP BY cu.customer_unique_id
)
SELECT COUNT(*) AS customers, SUM(orders > 1) AS repeat_customers,
       ROUND(100 * SUM(orders > 1) / COUNT(*), 2) AS repeat_pct
FROM c;

-- Q8. Delivery performance by customer state (states with at least 100 delivered orders)
SELECT cu.state, COUNT(*) AS delivered_orders,
       ROUND(AVG(o.delivery_days), 1) AS avg_delivery_days,
       ROUND(100 * AVG(1 - o.is_late), 1) AS on_time_pct,
       ROUND(AVG(o.review_score), 2) AS avg_review_score
FROM fact_orders o
JOIN dim_customer cu ON cu.customer_id = o.customer_id
WHERE o.order_status = 'delivered' AND o.delivered_ts IS NOT NULL
GROUP BY cu.state
HAVING COUNT(*) >= 100
ORDER BY avg_delivery_days DESC;

-- Q9. Payment type mix (uses the staging payments table)
SELECT payment_type, COUNT(DISTINCT order_id) AS orders, ROUND(SUM(payment_value), 2) AS total_value,
       ROUND(100 * SUM(payment_value) / SUM(SUM(payment_value)) OVER (), 1) AS value_share_pct
FROM stg_order_payments
GROUP BY payment_type
ORDER BY total_value DESC;

-- Q10. Seller concentration: top 10 sellers by revenue (share of total revenue)
WITH s AS (
    SELECT i.seller_id, SUM(i.price) AS revenue, COUNT(DISTINCT i.order_id) AS orders
    FROM fact_order_items i
    JOIN fact_orders o ON o.order_id = i.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY i.seller_id
)
SELECT RANK() OVER (ORDER BY revenue DESC) AS rnk, seller_id, orders, ROUND(revenue, 2) AS revenue,
       ROUND(100 * revenue / SUM(revenue) OVER (), 2) AS share_pct
FROM s
ORDER BY revenue DESC
LIMIT 10;
