# The Geography of Freight

**Where logistics weighs on the wallet and on customer satisfaction in Brazilian e-commerce**

> 🚧 **Status: in development.** This repository is being built in stages. The checklist at the bottom shows the progress.

## Business problem

An e-commerce platform serves customers in every region of Brazil, but it has no integrated view of **where shipping costs and delivery problems coincide with worse purchase experiences**. Without that view, it is hard to decide where to focus logistics improvements.

## Central question

> **Which markets show the highest logistics friction and should be prioritized for improvements to the purchase experience?**

## Hypotheses

Formulated before the analysis, to be tested (and possibly refuted):

1. **H1:** delivery delays are associated with lower review scores in every region, but with different intensity across regions.
2. **H2:** freight weighs more in regions far from seller hubs, even after controlling for product category and weight.
3. **H3:** markets with weaker logistics performance tend to have lower income and weaker infrastructure (territorial indicators from IBGE, the Brazilian statistics institute).

## Data

| Source | Use |
|---|---|
| [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle) | Orders, items, freight, delivery dates, reviews, customers, sellers and geolocation (2016-2018) |
| IBGE | Territorial indicators by municipality (population, GDP, income) |

The data files are **not** versioned in this repository. See [`data/README.md`](data/README.md) for download instructions.

## Approach

1. **SQL (PostgreSQL):** ingestion, cleaning, territorial dimension and analytical views with logistics indicators.
2. **Power BI:** star schema, DAX measures and an executive dashboard with two pages (geographic diagnosis, and the relationship between logistics, satisfaction and priorities).
3. **Prioritization matrix:** a score combining relative freight cost, delays, negative reviews and order volume, with a sensitivity analysis of the weights.
4. **Territorial interpretation:** reading the results in light of regional socioeconomic indicators.

Scope and data-quality decisions are documented in [`docs/data-decisions.md`](docs/data-decisions.md).

## Repository structure

```
geografia-do-frete/
├── data/            # raw data (not versioned)
├── sql/
│   ├── 01_staging/
│   ├── 02_dimensions/
│   ├── 03_metrics/
│   └── 04_powerbi_views/
├── docs/            # data decisions, data model and data dictionary
├── powerbi/         # dashboard
└── images/          # screenshots
```

## Limitations

- The Olist data covers **2016-2018**. The project is a historical case study: the method can be replicated with current data, but the results do not describe today's market.
- The association between territorial indicators and logistics performance is observed between **regions**, not individuals, and does not imply causality.
- Customer reviews are subject to response bias.

## Progress

- [x] Stage 0: repository setup
- [x] Stage 1: data ingestion and quality checks
- [ ] Stage 2: territorial dimension (IBGE)
- [ ] Stage 3: logistics metrics
- [ ] Stage 4: hypothesis analysis
- [ ] Stage 5: prioritization matrix
- [ ] Stage 6: Power BI dashboard
- [ ] Stage 7: interpretation and recommendation

## Author

Bruna Stall Blaskievicz · [LinkedIn](https://www.linkedin.com/in/brunablaskievicz)
