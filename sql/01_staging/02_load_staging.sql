-- =====================================================================
-- Project: The Geography of Freight
-- Stage 1 - Staging: load the Olist CSV files
--
-- How to run (in psql / the pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/01_staging/02_load_staging.sql
--
-- Prerequisites:
--   * tables created by 01_create_staging_tables.sql
--   * the Olist CSV files inside the data/ folder (no subfolder)
--
-- Note: \copy is a psql command (it reads the file on YOUR computer)
-- and must stay on a single line.
-- =====================================================================

\copy staging.customers FROM 'data/olist_customers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.geolocation FROM 'data/olist_geolocation_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.order_items FROM 'data/olist_order_items_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.order_payments FROM 'data/olist_order_payments_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.order_reviews FROM 'data/olist_order_reviews_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.orders FROM 'data/olist_orders_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.products FROM 'data/olist_products_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.sellers FROM 'data/olist_sellers_dataset.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')
\copy staging.product_category_translation FROM 'data/product_category_name_translation.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- Quick load check (row count per table)
SELECT 'customers' AS table_name, COUNT(*) AS row_count FROM staging.customers
UNION ALL SELECT 'geolocation', COUNT(*) FROM staging.geolocation
UNION ALL SELECT 'order_items', COUNT(*) FROM staging.order_items
UNION ALL SELECT 'order_payments', COUNT(*) FROM staging.order_payments
UNION ALL SELECT 'order_reviews', COUNT(*) FROM staging.order_reviews
UNION ALL SELECT 'orders', COUNT(*) FROM staging.orders
UNION ALL SELECT 'products', COUNT(*) FROM staging.products
UNION ALL SELECT 'sellers', COUNT(*) FROM staging.sellers
UNION ALL SELECT 'product_category_translation', COUNT(*) FROM staging.product_category_translation;
