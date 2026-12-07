-- =====================================================================
-- Project: The Geography of Freight
-- Stage 2 - Territorial dimension (final tables used by the analysis)
--
-- Creates two objects in the schema "dimensions":
--   dimensions.dim_municipality      one row per IBGE municipality, with
--                                    state, macro-region, 2022 population,
--                                    area and population density
--   dimensions.city_to_municipality  one row per Olist (city, state) pair,
--                                    with the matching IBGE municipality
--                                    code (NULL when there is no match)
--
-- How to run (in psql / the pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/02_dimensions/04_create_dimensions.sql
--
-- Prerequisites: scripts 01, 02 and 03 of this folder.
-- Re-runnable script. ASCII-only on purpose (see script 03).
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS dimensions;

DROP VIEW IF EXISTS dimensions.city_to_municipality;
DROP VIEW IF EXISTS dimensions.dim_municipality;

CREATE VIEW dimensions.dim_municipality AS
SELECT m.municipality_code,
       m.municipality_name,
       m.uf,
       m.uf_name,
       CASE LEFT(m.uf_code, 1)
            WHEN '1' THEN 'North'
            WHEN '2' THEN 'Northeast'
            WHEN '3' THEN 'Southeast'
            WHEN '4' THEN 'South'
            WHEN '5' THEN 'Central-West'
       END                                   AS macro_region,
       m.immediate_region_name,
       m.intermediate_region_name,
       p.population_2022::bigint             AS population_2022,
       REPLACE(p.area_km2, ',', '.')::numeric AS area_km2,
       ROUND(p.population_2022::numeric
             / NULLIF(REPLACE(p.area_km2, ',', '.')::numeric, 0), 1) AS density_per_km2
FROM ibge.municipalities m
LEFT JOIN ibge.population_2022 p
       ON p.municipality_code = m.municipality_code;

CREATE VIEW dimensions.city_to_municipality AS
SELECT customer_city,
       customer_state,
       municipality_code,
       is_matched
FROM clean.customer_city_match;

-- =====================================================================
-- Checks
-- =====================================================================

-- A) Expected: 5571 rows, 5570 with population (1 recent municipality has none)
SELECT COUNT(*)                                      AS municipalities,
       COUNT(population_2022)                        AS with_population,
       SUM(population_2022)                          AS total_population
FROM dimensions.dim_municipality;

-- B) Expected: one row per city/state pair (4270), no duplicates (dup_pairs = 0)
SELECT COUNT(*) AS pairs,
       COUNT(*) - COUNT(DISTINCT (customer_city, customer_state)) AS dup_pairs
FROM dimensions.city_to_municipality;

-- C) Orders by macro-region of the customer (unmatched orders appear as NULL)
SELECT d.macro_region,
       SUM(c.orders) AS orders,
       ROUND(100.0 * SUM(c.orders) / SUM(SUM(c.orders)) OVER (), 1) AS pct_orders
FROM clean.customer_city_match c
LEFT JOIN dimensions.dim_municipality d USING (municipality_code)
GROUP BY d.macro_region
ORDER BY orders DESC;
