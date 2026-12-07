-- =====================================================================
-- Project: The Geography of Freight
-- Stage 1 - Clean layer: views that apply the scope decisions
--           (see docs/data-decisions.md)
--
-- How to run (pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/01_staging/04_clean_views.sql
--
-- Idea: staging holds the RAW data (all text). Here we create VIEWS
-- (named saved queries) in the "clean" schema, which convert types and
-- apply the rules. Nothing is deleted from staging.
-- Re-runnable script: drops and recreates the views.
-- =====================================================================

-- Removes the earlier version of this layer, which used Portuguese names
-- (schema "limpo"). It does nothing if that schema does not exist.
DROP SCHEMA IF EXISTS limpo CASCADE;

CREATE SCHEMA IF NOT EXISTS clean;

-- Dropped in reverse order of dependency (orders_base uses the others).
DROP VIEW IF EXISTS clean.orders_base;
DROP VIEW IF EXISTS clean.freight_per_order;
DROP VIEW IF EXISTS clean.review_per_order;
DROP VIEW IF EXISTS clean.delivered_orders;
DROP VIEW IF EXISTS clean.products;


-- ---------------------------------------------------------------------
-- 1. delivered_orders
-- Rules: status 'delivered', with a customer delivery date, purchased
-- from Jan 2017 to Aug 2018 (months with consistent volume).
-- NULLIF(column, '') turns empty text into NULL; then ::timestamp
-- converts the text into a date/time.
-- ---------------------------------------------------------------------
CREATE VIEW clean.delivered_orders AS
SELECT
    order_id,
    customer_id,
    NULLIF(order_purchase_timestamp, '')::timestamp       AS purchased_at,
    NULLIF(order_approved_at, '')::timestamp              AS approved_at,
    NULLIF(order_delivered_carrier_date, '')::timestamp   AS shipped_at,
    NULLIF(order_delivered_customer_date, '')::timestamp  AS delivered_at,
    NULLIF(order_estimated_delivery_date, '')::timestamp  AS estimated_delivery_at
FROM staging.orders
WHERE order_status = 'delivered'
  AND NULLIF(order_delivered_customer_date, '') IS NOT NULL
  AND NULLIF(order_purchase_timestamp, '')::timestamp >= TIMESTAMP '2017-01-01'
  AND NULLIF(order_purchase_timestamp, '')::timestamp <  TIMESTAMP '2018-09-01';


-- ---------------------------------------------------------------------
-- 2. review_per_order
-- Rule: ONE review per order, the most recent one.
-- ROW_NUMBER() numbers the reviews of each order (PARTITION BY order_id),
-- from most recent to oldest; we keep only number 1.
-- This prevents an order from appearing duplicated in JOINs.
-- ---------------------------------------------------------------------
CREATE VIEW clean.review_per_order AS
SELECT
    order_id,
    review_id,
    score,
    answered_at
FROM (
    SELECT
        order_id,
        review_id,
        review_score::int                                   AS score,
        NULLIF(review_answer_timestamp, '')::timestamp      AS answered_at,
        ROW_NUMBER() OVER (
            PARTITION BY order_id
            ORDER BY NULLIF(review_answer_timestamp, '')::timestamp DESC NULLS LAST,
                     NULLIF(review_creation_date, '')::timestamp   DESC NULLS LAST,
                     review_id
        ) AS review_rank
    FROM staging.order_reviews
) t
WHERE review_rank = 1;


-- ---------------------------------------------------------------------
-- 3. freight_per_order
-- Rule: an order's freight and product value = sum of its items (the
-- original data records freight per item). is_zero_freight flags orders
-- whose total freight is 0.
-- ---------------------------------------------------------------------
CREATE VIEW clean.freight_per_order AS
SELECT
    order_id,
    COUNT(*)                          AS item_count,
    SUM(price::numeric)               AS products_value,
    SUM(freight_value::numeric)       AS freight_value,
    (SUM(freight_value::numeric) = 0) AS is_zero_freight
FROM staging.order_items
GROUP BY order_id;


-- ---------------------------------------------------------------------
-- 4. products
-- Rules: a product without category becomes 'uncategorized'; we use the
-- English category name when a translation exists (otherwise the original
-- name); zero or missing weight becomes NULL (not a real weight).
-- ---------------------------------------------------------------------
CREATE VIEW clean.products AS
SELECT
    p.product_id,
    COALESCE(
        NULLIF(t.product_category_name_english, ''),
        NULLIF(p.product_category_name, ''),
        'uncategorized'
    ) AS category,
    CASE
        WHEN NULLIF(p.product_weight_g, '')::numeric > 0
            THEN NULLIF(p.product_weight_g, '')::numeric
    END AS weight_g
FROM staging.products p
LEFT JOIN staging.product_category_translation t
       ON t.product_category_name = p.product_category_name;


-- ---------------------------------------------------------------------
-- 5. orders_base (one row per delivered order in scope)
-- Joins everything. We use LEFT JOIN so we do NOT lose orders that have
-- no items or no review (those fields stay NULL). Since each helper view
-- has at most 1 row per order, nothing gets duplicated.
-- ---------------------------------------------------------------------
CREATE VIEW clean.orders_base AS
SELECT
    o.order_id,
    o.purchased_at,
    o.approved_at,
    o.shipped_at,
    o.delivered_at,
    o.estimated_delivery_at,
    c.customer_unique_id,
    c.customer_zip_code_prefix  AS customer_zip_prefix,
    c.customer_city,
    c.customer_state,
    f.item_count,
    f.products_value,
    f.freight_value,
    f.is_zero_freight,
    (f.order_id IS NOT NULL)    AS has_items,
    r.score                     AS review_score
FROM clean.delivered_orders o
JOIN staging.customers c
       ON c.customer_id = o.customer_id
LEFT JOIN clean.freight_per_order f
       ON f.order_id = o.order_id
LEFT JOIN clean.review_per_order r
       ON r.order_id = o.order_id;


-- =====================================================================
-- CHECKS
-- =====================================================================
\echo
\echo '=== Rows per view ==='
SELECT 'delivered_orders' AS view_name, COUNT(*) AS row_count FROM clean.delivered_orders
UNION ALL SELECT 'review_per_order',   COUNT(*) FROM clean.review_per_order
UNION ALL SELECT 'freight_per_order',  COUNT(*) FROM clean.freight_per_order
UNION ALL SELECT 'products',           COUNT(*) FROM clean.products
UNION ALL SELECT 'orders_base',        COUNT(*) FROM clean.orders_base;

\echo
\echo '=== Duplication test on orders_base (no_duplication should be t) ==='
SELECT
    COUNT(*)                                AS row_count,
    COUNT(DISTINCT order_id)                AS distinct_orders,
    COUNT(*) = COUNT(DISTINCT order_id)     AS no_duplication
FROM clean.orders_base;

\echo
\echo '=== Coverage in orders_base ==='
SELECT
    COUNT(*)                          AS orders,
    COUNT(*) FILTER (WHERE has_items) AS with_items,
    COUNT(review_score)               AS with_review
FROM clean.orders_base;
