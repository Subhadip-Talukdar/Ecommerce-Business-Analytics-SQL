-- 05_views_functions.sql
-- 1. VIEW: order_summary
-- One row per order with revenue, freight, payment, review, delivery days, and late flag.
-- Pre-aggregates child tables to prevent fan-out (Issue 9).
DROP VIEW IF EXISTS order_summary;
CREATE VIEW order_summary AS
WITH item_totals AS (
    SELECT
        order_id,
        COUNT(order_item_id) AS item_count,
        ROUND(SUM(price), 2) AS item_revenue,
        ROUND(SUM(freight_value), 2) AS freight_value
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        ROUND(SUM(payment_value), 2) AS payment_value
    FROM order_payments
    GROUP BY order_id
)
SELECT
    o.order_id,
    o.customer_id,
    c.customer_unique_id,
    c.customer_state,
    o.order_status,
    o.order_purchase_timestamp,
    o.order_delivered_customer_date,
    o.order_estimated_delivery_date,
    COALESCE(i.item_count, 0) AS item_count,
    COALESCE(i.item_revenue, 0.00) AS item_revenue,
    COALESCE(i.freight_value, 0.00) AS freight_value,
    COALESCE(p.payment_value, 0.00) AS payment_value,
    r.review_score,
    CASE
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
        THEN DATEDIFF(o.order_delivered_customer_date, o.order_purchase_timestamp)
        ELSE NULL
    END AS delivery_days,
    CASE
        WHEN o.order_status = 'delivered'
             AND o.order_delivered_customer_date IS NOT NULL
             AND o.order_delivered_customer_date > o.order_estimated_delivery_date
        THEN 1
        ELSE 0
    END AS is_late
FROM orders o
LEFT JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN item_totals i ON o.order_id = i.order_id
LEFT JOIN payment_totals p ON o.order_id = p.order_id
LEFT JOIN order_reviews r ON o.order_id = r.order_id;

-- 2. STORED PROCEDURE: seller_scorecard(seller_id)
-- orders, revenue, average review, late %
DROP PROCEDURE IF EXISTS seller_scorecard;
DELIMITER $$
CREATE PROCEDURE seller_scorecard(IN p_seller_id CHAR(32))
BEGIN
    SELECT
        oi.seller_id,
        COUNT(DISTINCT oi.order_id) AS total_orders,
        ROUND(SUM(oi.price), 2) AS total_revenue,
        ROUND(AVG(r.review_score), 2) AS avg_review_score,
        ROUND(
            SUM(
                CASE
                    WHEN o.order_status = 'delivered'
                         AND o.order_delivered_customer_date IS NOT NULL
                         AND o.order_delivered_customer_date > o.order_estimated_delivery_date
                    THEN 1 ELSE 0
                END
            ) * 100.0 / NULLIF(
                SUM(
                    CASE
                        WHEN o.order_status = 'delivered'
                             AND o.order_delivered_customer_date IS NOT NULL
                        THEN 1 ELSE 0
                    END
                ), 0
            ),
            2
        ) AS late_delivery_pct
    FROM order_items oi
    JOIN orders o ON oi.order_id = o.order_id
    LEFT JOIN order_reviews r ON o.order_id = r.order_id
    WHERE oi.seller_id = p_seller_id
    GROUP BY oi.seller_id;
END$$
DELIMITER ;
-- Example call:
-- CALL seller_scorecard('4869f7a5dfa277a7dca6462dcf3b52b2');

-- TEST 5: order_summary view row count = orders
-- Expected: 99,441
SELECT
    COUNT(*) AS actual_val,
    (SELECT COUNT(*) FROM orders) AS expected_val
FROM order_summary;
/*
	1 row(s) returned
*/

-- TEST 6: Revenue from the view = revenue from the raw items
-- Expected: ~13,591,643.70 (13.59 M), diff = 0.00
SELECT
    ROUND((SELECT SUM(item_revenue) FROM order_summary), 2) AS view_revenue,
    ROUND((SELECT SUM(price) FROM order_items), 2) AS raw_items_revenue,
    ROUND(
        (SELECT SUM(item_revenue) FROM order_summary) -
        (SELECT SUM(price) FROM order_items),
        2
    ) AS diff;
/*
		1 row(s) returned
*/