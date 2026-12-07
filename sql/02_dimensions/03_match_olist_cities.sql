-- =====================================================================
-- Project: The Geography of Freight
-- Stage 2 - Match Olist customer cities to IBGE municipalities
--
-- Why: Olist only has a city NAME and a state for each customer. To bring
-- in IBGE data (population, area...) we need the IBGE municipality code.
-- Names are written differently in the two sources (accents, case,
-- apostrophes, spaces), so we compare a NORMALIZED version of the name
-- (lowercase, no accents, only letters/digits) together with the state.
--
-- How to run (in psql / the pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/02_dimensions/03_match_olist_cities.sql
--
-- Prerequisites: clean.orders_base (Stage 1) and ibge.municipalities (script 01).
-- Re-runnable script.
-- =====================================================================

-- NOTE: this file is ASCII-only on purpose (accented letters are written as
-- \XXXX Unicode escapes), so it runs on any Windows console encoding.
--
-- 1) Name normalizer: "Sao Joao d'Oeste" with accents -> "sao joao d oeste"
CREATE OR REPLACE FUNCTION ibge.normalize_name(txt TEXT)
RETURNS TEXT
LANGUAGE sql IMMUTABLE AS $$
    SELECT btrim(regexp_replace(
               lower(translate(txt,
                   U&'\00E1\00E0\00E2\00E3\00E4\00E9\00E8\00EA\00EB\00ED\00EC\00EE\00EF\00F3\00F2\00F4\00F5\00F6\00FA\00F9\00FB\00FC\00E7\00F1\00C1\00C0\00C2\00C3\00C4\00C9\00C8\00CA\00CB\00CD\00CC\00CE\00CF\00D3\00D2\00D4\00D5\00D6\00DA\00D9\00DB\00DC\00C7\00D1',
                   'aaaaaeeeeiiiiooooouuuucnAAAAAEEEEIIIIOOOOOUUUUCN')),
               '[^a-z0-9]+', ' ', 'g'))
$$;

-- 2) IBGE municipalities with their match key
DROP VIEW IF EXISTS clean.customer_city_match;
DROP VIEW IF EXISTS ibge.municipality_keys;
CREATE VIEW ibge.municipality_keys AS
SELECT municipality_code,
       municipality_name,
       uf,
       ibge.normalize_name(municipality_name) AS city_key
FROM ibge.municipalities;

-- 3) Every Olist (city, state) pair in scope, with its IBGE match (if any)
CREATE VIEW clean.customer_city_match AS
WITH olist AS (
    SELECT customer_city,
           customer_state,
           ibge.normalize_name(customer_city) AS city_key,
           COUNT(*)                           AS orders
    FROM clean.orders_base
    GROUP BY customer_city, customer_state, ibge.normalize_name(customer_city)
)
SELECT o.customer_city,
       o.customer_state,
       o.city_key,
       o.orders,
       m.municipality_code,
       m.municipality_name AS ibge_name,
       (m.municipality_code IS NOT NULL) AS is_matched
FROM olist o
LEFT JOIN ibge.municipality_keys m
       ON m.city_key = o.city_key
      AND m.uf       = o.customer_state;

-- =====================================================================
-- Checks
-- =====================================================================

-- A) The IBGE key must be unique per state (otherwise a join would duplicate rows)
-- Expected: 0 rows
SELECT uf, city_key, COUNT(*) AS n
FROM ibge.municipality_keys
GROUP BY uf, city_key
HAVING COUNT(*) > 1;

-- B) No duplication: orders in the match view = orders in orders_base
-- Expected: same_total = t
SELECT (SELECT SUM(orders) FROM clean.customer_city_match) = (SELECT COUNT(*) FROM clean.orders_base) AS same_total;

-- C) Match rate (this is the number we document)
SELECT COUNT(*)                                              AS city_state_pairs,
       COUNT(*) FILTER (WHERE is_matched)                    AS pairs_matched,
       SUM(orders)                                           AS orders,
       SUM(orders) FILTER (WHERE is_matched)                 AS orders_matched,
       ROUND(100.0 * SUM(orders) FILTER (WHERE is_matched) / SUM(orders), 2) AS pct_orders_matched
FROM clean.customer_city_match;

-- D) The 20 unmatched cities with the most orders (to decide how to fix them)
SELECT customer_city, customer_state, city_key, orders
FROM clean.customer_city_match
WHERE NOT is_matched
ORDER BY orders DESC
LIMIT 20;
