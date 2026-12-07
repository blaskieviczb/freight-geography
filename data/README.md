# Data

The data files are **not versioned** in this repository (they are excluded by `.gitignore`). To reproduce the project, download them and place them in this folder.

## Olist dataset (Kaggle)

1. Download the **Brazilian E-Commerce Public Dataset by Olist**: <https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce> (a free Kaggle account is required). Check the license shown on the dataset page before reusing the data.
2. Unzip it and copy the 9 CSV files directly into this `data/` folder, without subfolders:

```
olist_customers_dataset.csv
olist_geolocation_dataset.csv
olist_order_items_dataset.csv
olist_order_payments_dataset.csv
olist_order_reviews_dataset.csv
olist_orders_dataset.csv
olist_products_dataset.csv
olist_sellers_dataset.csv
product_category_name_translation.csv
```

The loading script is `sql/01_staging/02_load_staging.sql`.

## IBGE data

### Municipality list (Brazilian Territorial Division, DTB 2025)

1. Download `DTB_2025.zip` from IBGE: <https://geoftp.ibge.gov.br/organizacao_do_territorio/estrutura_territorial/divisao_territorial/2025/DTB_2025.zip>
2. Open `RELATORIO_DTB_BRASIL_2025_MUNICIPIOS.xls` (sheet `DTB_Municípios`). The table header is on row 7.
3. Save the municipality table as `data/ibge_municipalities_2025.csv` (UTF-8) with these columns: `municipality_code`, `municipality_name`, `uf`, `uf_code`, `uf_name`, `intermediate_region_code`, `intermediate_region_name`, `immediate_region_code`, `immediate_region_name`. The state abbreviation (`uf`) is added from the 2-digit state code, because the IBGE file only has the state name.

The loading script is `sql/02_dimensions/01_load_ibge_municipalities.sql`.

### Population and area (2022 Census)

1. Download the basic municipality aggregates (CSV, zipped, ~320 KB): <https://ftp.ibge.gov.br/Censos/Censo_Demografico_2022/Agregados_por_Setores_Censitarios/Agregados_por_Municipio_csv/Agregados_por_municipios_basico_BR_20260520.zip>
2. Unzip `Agregados_por_municipios_basico_BR.csv` (separator `;`, Latin-1 encoding, decimal comma).
3. Keep 5 columns and save as `data/ibge_census2022_population.csv` (UTF-8, decimal point): `municipality_code` (`CD_MUN`), `municipality_name` (`NM_MUN`), `uf_code` (`CD_UF`), `population_2022` (`v0001`, total residents) and `area_km2` (`AREA_KM2`).

The loading script is `sql/02_dimensions/02_load_ibge_population.sql`.

### Municipal GDP

Download instructions will be added when this source is loaded.
