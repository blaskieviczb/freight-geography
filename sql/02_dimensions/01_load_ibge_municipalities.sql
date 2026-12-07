-- =====================================================================
-- Project: The Geography of Freight
-- Stage 2 - IBGE: load the official list of Brazilian municipalities
--
-- Source: IBGE, Brazilian Territorial Division (DTB) 2025,
--         file RELATORIO_DTB_BRASIL_2025_MUNICIPIOS.xls
--         https://geoftp.ibge.gov.br/organizacao_do_territorio/estrutura_territorial/divisao_territorial/2025/DTB_2025.zip
--
-- How to run (in psql / the pgAdmin PSQL Tool), from the repository root:
--   \cd 'C:/path/to/your/repository'
--   \i sql/02_dimensions/01_load_ibge_municipalities.sql
--
-- Prerequisite: data/ibge_municipalities_2025.csv (see data/README.md).
-- Re-runnable script: drops and recreates the table.
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS ibge;

DROP TABLE IF EXISTS ibge.municipalities;
CREATE TABLE ibge.municipalities (
    municipality_code         TEXT,   -- 7-digit IBGE code (first 2 digits = state)
    municipality_name         TEXT,   -- official name, with accents
    uf                        TEXT,   -- state abbreviation (e.g. SP)
    uf_code                   TEXT,   -- 2-digit state code
    uf_name                   TEXT,   -- state name
    intermediate_region_code  TEXT,
    intermediate_region_name  TEXT,
    immediate_region_code     TEXT,
    immediate_region_name     TEXT
);

-- \copy is a psql command and must stay on a single line.
\copy ibge.municipalities FROM 'data/ibge_municipalities_2025.csv' WITH (FORMAT csv, HEADER true, ENCODING 'UTF8')

-- Load checks
-- Expected: 5571 rows, 5571 distinct codes, 27 states
-- (5570 municipalities + the district of Fernando de Noronha, as listed by IBGE)
SELECT COUNT(*)                          AS row_count,
       COUNT(DISTINCT municipality_code) AS distinct_codes,
       COUNT(DISTINCT uf)                AS states
FROM ibge.municipalities;

-- Sample: the first 5 municipalities of Sao Paulo state
SELECT municipality_code, municipality_name, uf
FROM ibge.municipalities
WHERE uf = 'SP'
ORDER BY municipality_name
LIMIT 5;
