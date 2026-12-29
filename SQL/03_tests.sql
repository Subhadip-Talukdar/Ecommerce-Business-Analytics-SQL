-- 03_tests.sql
-- TEST 1: Orders with no items
-- Expected: 775 (canceled / unavailable)
SELECT
    COUNT(*) AS actual_val,
    775 AS expected_val
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE oi.order_id IS NULL;
-- Explanation breakdown for Test 1 (canceled / unavailable, etc.)
SELECT
    o.order_status,
    COUNT(*) AS orders_without_items
FROM orders o
LEFT JOIN order_items oi ON o.order_id = oi.order_id
WHERE oi.order_id IS NULL
GROUP BY o.order_status
ORDER BY orders_without_items DESC;

-- TEST 2: Items whose order_id isn't in orders (FK integrity)
-- Expected: 0
SELECT
    COUNT(*) AS actual_val,
    0 AS expected_val
FROM order_items oi
LEFT JOIN orders o ON oi.order_id = o.order_id
WHERE o.order_id IS NULL;

-- TEST 3: SUM(payment_value) vs SUM(price + freight) per order (diff > R$1)
-- Expected: 249 of 98,665 orders (installment interest, vouchers)
WITH item_totals AS (
    SELECT
        order_id,
        ROUND(SUM(price + freight_value), 2) AS order_total
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        ROUND(SUM(payment_value), 2) AS payment_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    COUNT(*) AS actual_val,
    249 AS expected_val
FROM item_totals i
JOIN payment_totals p ON i.order_id = p.order_id
WHERE ABS(p.payment_total - i.order_total) > 1.00;
-- Investigate top 10 largest payment vs. item+freight discrepancies
WITH item_totals AS (
    SELECT
        order_id,
        ROUND(SUM(price + freight_value), 2) AS order_total
    FROM order_items
    GROUP BY order_id
),
payment_totals AS (
    SELECT
        order_id,
        ROUND(SUM(payment_value), 2) AS payment_total
    FROM order_payments
    GROUP BY order_id
)
SELECT
    i.order_id,
    i.order_total,
    p.payment_total,
    ROUND(p.payment_total - i.order_total, 2) AS diff
FROM item_totals i
JOIN payment_totals p ON i.order_id = p.order_id
WHERE ABS(p.payment_total - i.order_total) > 1.00
ORDER BY ABS(p.payment_total - i.order_total) DESC
LIMIT 10;

-- TEST 4: Distinct customer_unique_id
-- Expected: 96,096
SELECT
    COUNT(DISTINCT customer_unique_id) AS actual_val,
    96096 AS expected_val
FROM customers;

/*
	NOTE: Tests 5 and 6 (order_summary view row count & revenue reconciliation)
	have been moved to the end of 05_views_functions.sql so they execute right
	after VIEW order_summary is created, keeping scripts runnable in order (01 -> 05).
*/