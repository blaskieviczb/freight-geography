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

Municipality list, population (2022 Census) and municipal GDP. Download instructions will be added in Stage 2.
