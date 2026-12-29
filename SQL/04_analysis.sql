-- 04_analysis.sql
-- SALES
-- Monthly revenue, orders, AOV; MoM growth with LAG()
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
        COUNT(DISTINCT o.order_id) AS total_orders,
        ROUND(SUM(oi.price), 2) AS revenue,
        ROUND(SUM(oi.price) / COUNT(DISTINCT o.order_id), 2) AS aov
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
)
SELECT
    order_month,
    total_orders,
    revenue,
    aov,
    LAG(revenue) OVER (ORDER BY order_month) AS prev_month_revenue,
    ROUND(
        (revenue - LAG(revenue) OVER (ORDER BY order_month)) * 100.0
        / NULLIF(LAG(revenue) OVER (ORDER BY order_month), 0),
        2
    ) AS mom_growth_pct
FROM monthly_sales
ORDER BY order_month;
/*
	24 row(s) returned
*/

-- Top 10 categories by revenue and by units
-- a. By Revenue
SELECT
    p.product_category_name_english AS category,
    COUNT(oi.order_item_id) AS units_sold,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.product_category_name_english
ORDER BY total_revenue DESC
LIMIT 10;
/*
	10 row(s) returned
*/

-- b. By Units Sold
SELECT
    p.product_category_name_english AS category,
    COUNT(oi.order_item_id) AS units_sold,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN products p ON oi.product_id = p.product_id
JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY p.product_category_name_english
ORDER BY units_sold DESC
LIMIT 10;
/*
	10 row(s) returned
*/

-- Revenue by customer state; seller-state -> customer-state flow matrix
-- a. Revenue by Customer State
SELECT
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    ROUND(SUM(oi.price) * 100.0 / SUM(SUM(oi.price)) OVER (), 2) AS revenue_share_pct
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
JOIN order_items oi ON o.order_id = oi.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY c.customer_state
ORDER BY total_revenue DESC;
/*
	27 row(s) returned
*/

-- b. Seller-state -> Customer-state flow matrix (top 20 routes by revenue)
SELECT
    s.seller_state,
    c.customer_state,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
JOIN customers c ON o.customer_id = c.customer_id
JOIN sellers s ON oi.seller_id = s.seller_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY s.seller_state, c.customer_state
ORDER BY total_revenue DESC
LIMIT 20;
/*
	20 row(s) returned
*/

-- Black Friday vs normal-week revenue (Nov 2017 peak week: 2017-11-20 to 2017-11-26)
WITH weekly_sales AS (
    SELECT
        YEARWEEK(o.order_purchase_timestamp, 1) AS year_week,
        MIN(DATE(o.order_purchase_timestamp)) AS week_start,
        COUNT(DISTINCT o.order_id) AS orders_count,
        ROUND(SUM(oi.price), 2) AS weekly_revenue
    FROM orders o
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_purchase_timestamp >= '2017-01-01'
      AND o.order_purchase_timestamp < '2018-01-01'
      AND o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY YEARWEEK(o.order_purchase_timestamp, 1)
)
SELECT
    CASE
        WHEN week_start BETWEEN '2017-11-18' AND '2017-11-25' THEN 'Black Friday Week (2017)'
        ELSE 'Normal 2017 Week (Avg)'
    END AS period_type,
    COUNT(*) AS weeks_counted,
    ROUND(AVG(orders_count), 0) AS avg_weekly_orders,
    ROUND(AVG(weekly_revenue), 2) AS avg_weekly_revenue
FROM weekly_sales
GROUP BY period_type;
/*
	2 row(s) returned
*/

-- CUSTOMERS
-- New vs returning customers per month
WITH customer_orders AS (
    SELECT
        c.customer_unique_id,
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
        DATE_FORMAT(
            MIN(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id),
            '%Y-%m'
        ) AS first_order_month
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
)
SELECT
    order_month,
    COUNT(DISTINCT CASE WHEN order_month = first_order_month THEN customer_unique_id END) AS new_customers,
    COUNT(DISTINCT CASE WHEN order_month > first_order_month THEN customer_unique_id END) AS returning_customers
FROM customer_orders
GROUP BY order_month
ORDER BY order_month;
/*
	24 row(s) returned
*/

-- Repeat-purchase rate
WITH order_counts AS (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
)
SELECT
    COUNT(*) AS total_unique_customers,
    SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(
        SUM(CASE WHEN total_orders >= 2 THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS repeat_purchase_rate_pct
FROM order_counts;
/*
	1 row(s) returned
*/

-- Cohort retention matrix: first-order month x months since
WITH cohort_data AS (
    SELECT
        c.customer_unique_id,
        DATE_FORMAT(
            MIN(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id),
            '%Y-%m'
        ) AS cohort_month,
        TIMESTAMPDIFF(
            MONTH,
            DATE_FORMAT(
                MIN(o.order_purchase_timestamp) OVER (PARTITION BY c.customer_unique_id),
                '%Y-%m-01'
            ),
            DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m-01')
        ) AS month_index
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
),
cohort_sizes AS (
    SELECT
        cohort_month,
        COUNT(DISTINCT customer_unique_id) AS cohort_size
    FROM cohort_data
    WHERE month_index = 0
    GROUP BY cohort_month
)
SELECT
    cd.cohort_month,
    cs.cohort_size,
    cd.month_index,
    COUNT(DISTINCT cd.customer_unique_id) AS active_customers,
    ROUND(COUNT(DISTINCT cd.customer_unique_id) * 100.0 / cs.cohort_size, 2) AS retention_pct
FROM cohort_data cd
JOIN cohort_sizes cs ON cd.cohort_month = cs.cohort_month
WHERE cd.month_index <= 12
GROUP BY cd.cohort_month, cs.cohort_size, cd.month_index
ORDER BY cd.cohort_month, cd.month_index;
/*
	189 row(s) returned
*/

-- RFM with NTILE(5); segment sizes and revenue
WITH reference_date AS (
    SELECT DATE_ADD(MAX(order_purchase_timestamp), INTERVAL 1 DAY) AS ref_dt
    FROM orders
),
rfm_base AS (
    SELECT
        c.customer_unique_id,
        DATEDIFF((SELECT ref_dt FROM reference_date), MAX(o.order_purchase_timestamp)) AS recency_days,
        COUNT(DISTINCT o.order_id) AS frequency,
        ROUND(SUM(oi.price), 2) AS monetary
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY c.customer_unique_id
),
rfm_scores AS (
    SELECT
        customer_unique_id,
        recency_days,
        frequency,
        monetary,
        NTILE(5) OVER (ORDER BY recency_days DESC) AS r_score,
        NTILE(5) OVER (ORDER BY frequency ASC) AS f_score,
        NTILE(5) OVER (ORDER BY monetary ASC) AS m_score
    FROM rfm_base
),
rfm_segments AS (
    SELECT
        *,
        CASE
            WHEN r_score >= 4 AND f_score >= 4 AND m_score >= 4 THEN 'Champions'
            WHEN r_score >= 3 AND f_score >= 3 THEN 'Loyal Customers'
            WHEN r_score >= 4 AND f_score <= 2 THEN 'New / Recent Buyers'
            WHEN r_score <= 2 AND f_score >= 3 THEN 'At Risk'
            ELSE 'Hibernating / One-Time'
        END AS segment
    FROM rfm_scores
)
SELECT
    segment,
    COUNT(*) AS customer_count,
    ROUND(SUM(monetary), 2) AS total_revenue,
    ROUND(AVG(monetary), 2) AS avg_monetary,
    ROUND(AVG(recency_days), 0) AS avg_recency_days
FROM rfm_segments
GROUP BY segment
ORDER BY total_revenue DESC;
/*
	5 row(s) returned
*/

-- PAYMENTS
-- a. Share by payment type
SELECT
    payment_type,
    COUNT(*) AS transaction_count,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(SUM(payment_value) * 100.0 / SUM(SUM(payment_value)) OVER (), 2) AS payment_share_pct,
    ROUND(AVG(payment_installments), 2) AS avg_installments
FROM order_payments
GROUP BY payment_type
ORDER BY total_payment_value DESC;
/*
	5 row(s) returned
*/

-- b. Average installments by price band
SELECT
    CASE
        WHEN payment_value < 50 THEN '1. Under R$50'
        WHEN payment_value < 150 THEN '2. R$50 - R$149'
        WHEN payment_value < 300 THEN '3. R$150 - R$299'
        WHEN payment_value < 500 THEN '4. R$300 - R$499'
        ELSE '5. R$500+'
    END AS price_band,
    COUNT(*) AS payment_rows,
    ROUND(AVG(payment_installments), 2) AS avg_installments
FROM order_payments
WHERE payment_type = 'credit_card'
GROUP BY price_band
ORDER BY price_band;
/*
	5 row(s) returned
*/

-- c. Orders paid with 2+ methods
SELECT
    COUNT(*) AS orders_with_multiple_methods
FROM (
    SELECT order_id
    FROM order_payments
    GROUP BY order_id
    HAVING COUNT(DISTINCT payment_type) >= 2
) AS multi_pay;
/*
	1 row(s) returned
*/

-- DELIVERY & SATISFACTION
-- Average and median delivery days by state
WITH delivery_days_cte AS (
    SELECT
        c.customer_state,
        DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp) AS delivery_days
    FROM orders o
    JOIN customers c ON o.customer_id = c.customer_id
    WHERE o.order_status = 'delivered'
      AND o.order_delivered_customer_date IS NOT NULL
),
ranked_delivery AS (
    SELECT
        customer_state,
        delivery_days,
        ROW_NUMBER() OVER (PARTITION BY customer_state ORDER BY delivery_days) AS rn,
        COUNT(*) OVER (PARTITION BY customer_state) AS cnt
    FROM delivery_days_cte
)
SELECT
    customer_state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(delivery_days), 2) AS avg_delivery_days,
    ROUND(AVG(CASE WHEN rn IN (FLOOR((cnt + 1) / 2), CEIL((cnt + 1) / 2)) THEN delivery_days END), 1) AS median_delivery_days
FROM ranked_delivery
GROUP BY customer_state
ORDER BY avg_delivery_days ASC;
/*
	27 row(s) returned
*/

-- Late % by state and month
-- a. By State
SELECT
    c.customer_state,
    COUNT(*) AS delivered_orders,
    SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) AS late_orders,
    ROUND(
        SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS late_pct
FROM orders o
JOIN customers c ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY late_pct DESC;
/*
	27 row(s) returned
*/

-- b. By Month
SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(*) AS delivered_orders,
    SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) AS late_orders,
    ROUND(
        SUM(CASE WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS late_pct
FROM orders o
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m')
ORDER BY order_month;
/*
	23 row(s) returned
*/

-- Average review for late vs on-time; % of 1–2 star reviews
SELECT
    CASE
        WHEN o.order_delivered_customer_date > o.order_estimated_delivery_date THEN 'Late'
        ELSE 'On-Time'
    END AS delivery_status,
    COUNT(*) AS reviewed_orders,
    ROUND(AVG(r.review_score), 2) AS avg_review_score,
    ROUND(
        SUM(CASE WHEN r.review_score IN (1, 2) THEN 1 ELSE 0 END) * 100.0 / COUNT(*),
        2
    ) AS pct_1_to_2_stars
FROM orders o
JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status = 'delivered'
  AND o.order_delivered_customer_date IS NOT NULL
GROUP BY delivery_status;
/*
	2 row(s) returned
*/

-- SELLERS
-- a. Top 10 sellers using DENSE_RANK()
WITH seller_rev AS (
    SELECT
        oi.seller_id,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        ROUND(SUM(oi.price), 2) AS total_revenue
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY oi.seller_id
)
SELECT
    seller_id,
    total_orders,
    total_revenue,
    DENSE_RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank
FROM seller_rev
ORDER BY revenue_rank
LIMIT 10;
/*
	10 row(s) returned
*/

-- b. Revenue share of the top 10% of sellers
WITH seller_rev AS (
    SELECT
        oi.seller_id,
        SUM(oi.price) AS total_revenue
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    WHERE o.order_status NOT IN ('canceled', 'unavailable')
    GROUP BY oi.seller_id
),
seller_deciles AS (
    SELECT
        seller_id,
        total_revenue,
        NTILE(10) OVER (ORDER BY total_revenue DESC) AS rev_decile
    FROM seller_rev
)
SELECT
    CASE WHEN rev_decile = 1 THEN 'Top 10% Sellers' ELSE 'Remaining 90% Sellers' END AS seller_tier,
    COUNT(*) AS seller_count,
    ROUND(SUM(total_revenue), 2) AS tier_revenue,
    ROUND(SUM(total_revenue) * 100.0 / SUM(SUM(total_revenue)) OVER (), 2) AS revenue_share_pct
FROM seller_deciles
GROUP BY seller_tier;
/*
	2 row(s) returned
*/

-- Sellers with average review < 3 and > 50 orders (risk list)
SELECT
    oi.seller_id,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    ROUND(SUM(oi.price), 2) AS total_revenue,
    ROUND(AVG(r.review_score), 2) AS avg_review_score
FROM order_items oi
JOIN orders o ON oi.order_id = o.order_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id
WHERE o.order_status NOT IN ('canceled', 'unavailable')
GROUP BY oi.seller_id
HAVING COUNT(DISTINCT oi.order_id) > 50
   AND AVG(r.review_score) < 3.00
ORDER BY avg_review_score ASC, total_orders DESC;
/*
	6 row(s) returned
*/