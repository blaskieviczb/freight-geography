-- =====================================================================
-- Project: The Geography of Freight
-- Stage 2 - IBGE: load population and area per municipality (2022 Census)
--
-- Source: IBGE, Census 2022, aggregates by municipality (basic file).
--         Variable V0001 = total resident population.
--
-- How to run (in psql / the pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/02_dimensions/02_load_ibge_population.sql
--
-- Prerequisites: data/ibge_census2022_population.csv (see data/README.md).
-- Re-runnable script: drops and recreates the table.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS ibge;

DROP TABLE IF EXISTS ibge.population_2022;
CREATE TABLE ibge.population_2022 (
    municipality_code  TEXT,   -- 7-digit IBGE code
    municipality_name  TEXT,
    uf_code            TEXT,
    population_2022    TEXT,   -- total residents (converted to integer later)
    area_km2           TEXT    -- area in km2 (converted to numeric later)
);

-- \copy is a psql command and must stay on a single line.
\copy ibge.population_2022 FROM 'data/ibge_census2022_population.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- Load checks
-- Expected: 5570 rows, 5570 distinct codes, total population 203080756
SELECT COUNT(*)                          AS row_count,
       COUNT(DISTINCT municipality_code) AS distinct_codes,
       SUM(population_2022::bigint)      AS total_population
FROM ibge.population_2022;

-- Expected: Sao Paulo = 11451999
SELECT municipality_code, municipality_name, population_2022
FROM ibge.population_2022
WHERE municipality_code = '3550308';

-- Municipalities in the DTB 2025 list that are not in the 2022 Census
-- Expected: 1 row (5101837, Boa Esperanca do Norte - a recent municipality)
SELECT m.municipality_code, m.municipality_name, m.uf
FROM ibge.municipalities m
LEFT JOIN ibge.population_2022 p USING (municipality_code)
WHERE p.municipality_code IS NULL;
