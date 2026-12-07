-- =====================================================================
-- Project: The Geography of Freight
-- Stage 1 - Data quality checks (staging layer)
--
-- Goal: understand the problems in the data BEFORE analyzing it, so we
-- can decide (and document) the scope of the analysis.
--
-- How to run (pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/01_staging/03_data_quality_checks.sql
--
-- This script only READS data (SELECT). It changes nothing.
-- Reminder: in staging every column is TEXT. Dates in the format
-- 'YYYY-MM-DD hh:mm:ss' sort correctly even as text.
-- =====================================================================


\echo
\echo '=== A. Orders by status ==='
-- How many orders are in each state (delivered, canceled, etc.)?
SELECT
    order_status,
    COUNT(*) AS order_count,
    ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 2) AS pct_of_orders
FROM staging.orders
GROUP BY order_status
ORDER BY order_count DESC;


\echo
\echo '=== B. Missing dates in the orders table ==='
-- How many orders lack each date? (NULL or empty text)
SELECT
    COUNT(*) AS total_orders,
    COUNT(*) FILTER (WHERE order_approved_at IS NULL OR order_approved_at = '')
        AS missing_approval_date,
    COUNT(*) FILTER (WHERE order_delivered_carrier_date IS NULL OR order_delivered_carrier_date = '')
        AS missing_carrier_date,
    COUNT(*) FILTER (WHERE order_delivered_customer_date IS NULL OR order_delivered_customer_date = '')
        AS missing_customer_delivery_date,
    COUNT(*) FILTER (WHERE order_estimated_delivery_date IS NULL OR order_estimated_delivery_date = '')
        AS missing_estimated_date
FROM staging.orders;


\echo
\echo '=== C. Inconsistencies between status and delivery date ==='
-- C1: "delivered" orders WITHOUT a customer delivery date
-- C2: orders that are NOT "delivered" but HAVE a delivery date
SELECT
    COUNT(*) FILTER (
        WHERE order_status = 'delivered'
          AND (order_delivered_customer_date IS NULL OR order_delivered_customer_date = '')
    ) AS delivered_without_delivery_date,
    COUNT(*) FILTER (
        WHERE order_status <> 'delivered'
          AND order_delivered_customer_date IS NOT NULL
          AND order_delivered_customer_date <> ''
    ) AS not_delivered_with_delivery_date
FROM staging.orders;


\echo
\echo '=== D. Duplicates in orders and customers ==='
-- order_id should be unique in orders.
-- customer_id is unique per order; customer_unique_id identifies the PERSON
-- (one person can place several orders).
SELECT
    (SELECT COUNT(*) FROM staging.orders)                        AS orders_rows,
    (SELECT COUNT(DISTINCT order_id) FROM staging.orders)        AS distinct_order_ids,
    (SELECT COUNT(*) FROM staging.customers)                     AS customers_rows,
    (SELECT COUNT(DISTINCT customer_id) FROM staging.customers)  AS distinct_customer_ids,
    (SELECT COUNT(DISTINCT customer_unique_id) FROM staging.customers) AS unique_customers;


\echo
\echo '=== E. Reviews per order ==='
-- Can an order have 0, 1 or more reviews? If it has more than one,
-- a direct JOIN with reviews DUPLICATES orders ("fan-out" effect).
SELECT
    reviews_per_order,
    COUNT(*) AS order_count
FROM (
    SELECT order_id, COUNT(*) AS reviews_per_order
    FROM staging.order_reviews
    GROUP BY order_id
) t
GROUP BY reviews_per_order
ORDER BY reviews_per_order;

\echo '--- orders with NO review ---'
SELECT COUNT(*) AS orders_without_review
FROM staging.orders o
LEFT JOIN (SELECT DISTINCT order_id FROM staging.order_reviews) r
       ON r.order_id = o.order_id
WHERE r.order_id IS NULL;


\echo
\echo '=== F. Items per order and orders without items ==='
-- Freight (freight_value) is recorded per ITEM, not per order.
-- To get an order's freight we need to sum its items.
SELECT
    COUNT(*)                  AS item_rows,
    COUNT(DISTINCT order_id)  AS orders_with_items
FROM staging.order_items;

\echo '--- orders that do not appear in order_items ---'
SELECT COUNT(*) AS orders_without_items
FROM staging.orders o
LEFT JOIN (SELECT DISTINCT order_id FROM staging.order_items) i
       ON i.order_id = o.order_id
WHERE i.order_id IS NULL;


\echo
\echo '=== G. Period covered (orders per month) ==='
-- The first and last months are usually incomplete; this justifies the time window.
SELECT
    LEFT(order_purchase_timestamp, 7) AS year_month,
    COUNT(*) AS order_count
FROM staging.orders
GROUP BY 1
ORDER BY 1;


\echo
\echo '=== H. Freight and price: zero or odd values ==='
-- Zero freight distorts "freight as a % of product value". We need to know how many there are.
SELECT
    COUNT(*)                                           AS items,
    COUNT(*) FILTER (WHERE freight_value::numeric = 0) AS zero_freight_items,
    COUNT(*) FILTER (WHERE price::numeric = 0)         AS zero_price_items,
    MIN(freight_value::numeric)                        AS min_freight,
    MAX(freight_value::numeric)                        AS max_freight,
    ROUND(AVG(freight_value::numeric), 2)              AS avg_freight
FROM staging.order_items;


\echo
\echo '=== I. Products without category or weight ==='
-- Category and weight will be used to control for freight. How many are missing?
SELECT
    COUNT(*) AS products,
    COUNT(*) FILTER (WHERE product_category_name IS NULL OR product_category_name = '')
        AS missing_category,
    COUNT(*) FILTER (WHERE product_weight_g IS NULL OR product_weight_g = '')
        AS missing_weight,
    COUNT(*) FILTER (WHERE product_weight_g = '0')
        AS zero_weight
FROM staging.products;


\echo
\echo '=== J. Customer states ==='
-- We expect 27 states. Anything else points to a typo.
SELECT
    customer_state,
    COUNT(*) AS customers
FROM staging.customers
GROUP BY customer_state
ORDER BY customers DESC;

\echo
\echo '=== End of checks ==='
