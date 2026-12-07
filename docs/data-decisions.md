# Data decisions

Record of the data-quality checks run on the `staging` layer and of the scope rules applied in the `clean` layer. The code is in `sql/01_staging/` (`03_data_quality_checks.sql` and `04_clean_views.sql`) and, for the territorial dimension, in `sql/02_dimensions/`.

## What we found

| Topic | Finding | Impact |
|---|---|---|
| Order status | 97.0% delivered (96,478 of 99,441). The rest are in progress or did not complete (shipped, canceled, unavailable, etc.) | Measuring delays and satisfaction requires delivered orders |
| Missing dates | 2,965 orders without a customer delivery date | Without the date there is no delivery time or delay |
| Inconsistencies | 8 "delivered" orders without a delivery date; 6 "not delivered" orders with a delivery date | Data errors, handled by exclusion |
| Duplicates | `order_id` is unique (99,441). `customer_unique_id` has 96,096 distinct values | To count people, use `customer_unique_id` |
| Reviews | 98,126 orders with 1 review, 547 with 2 or 3, 768 with none | A direct JOIN would duplicate orders |
| Items and freight | 112,650 items in 98,666 orders; freight is recorded per item | Order freight is the sum of its items |
| Period | Almost no orders in 2016 or after August 2018; consistent volume from Jan 2017 to Aug 2018 | Time window |
| Zero freight | 383 items (0.3%) with zero freight | Distorts freight as a % of product value |
| Products | 610 without category, 2 without weight, 4 with zero weight | Category and weight will be used to compare freight fairly |
| States | 27 states, with very uneven volume (SP: 41,746 customers; RR: 46) | Requires a minimum volume per market |

## Scope decisions

1. **Orders:** only status `delivered` with a customer delivery date.
2. **Period:** orders purchased from 2017-01-01 to 2018-08-31, the months with consistent volume.
3. **Reviews:** one per order, the most recent (by answer date). Orders without a review stay in the logistics metrics and are left out of the satisfaction metrics.
4. **Order freight:** sum of the item freight values. Orders with zero freight are kept and flagged in `is_zero_freight`, so we can test whether they change the conclusions.
5. **Products without category:** labeled `uncategorized` and excluded from category comparisons. Zero or missing weight is treated as unknown (`NULL`).
6. **Minimum volume per market:** to be defined in the metrics stage, after looking at the distribution of orders by state.

## Resulting scope

| Step | Orders |
|---|---|
| Delivered orders (by status) | 96,478 |
| After requiring a delivery date and the Jan 2017 to Aug 2018 window (`orders_base`) | 96,203 |
| With items (freight can be computed) | 96,203 |
| With a review | 95,560 |

Tests performed: `orders_base` has exactly one row per order, with no duplication.

## Stage 2: territorial dimension (IBGE)

Olist only gives the customer's city name and state. To add population and area, each city is matched to an IBGE municipality code (`sql/02_dimensions/`).

**Sources:** IBGE Brazilian Territorial Division (DTB) 2025 for the municipality list (5,571 rows, 27 states) and the 2022 Census aggregates by municipality for population and area (5,570 municipalities, 203,080,756 residents). The one municipality in the DTB list without Census data is Boa Esperança do Norte (MT).

**Matching rule:** the city name is normalized (lowercase, no accents, only letters and digits) and joined with the state. Both the Olist name and the IBGE name go through the same function, `ibge.normalize_name`.

**Result:**

| Measure | Value |
|---|---|
| Distinct (city, state) pairs in scope | 4,270 |
| Pairs matched to an IBGE municipality | 3,993 |
| Orders in scope | 96,203 |
| Orders matched | 95,613 (**99.39%**) |
| Orders without a match | 590 (0.61%) |

**Why some cities do not match** (top unmatched cities by orders): spelling or typing errors (e.g. `piumhii`), the official IBGE name differs from the common one (e.g. `parati` vs. Paraty, `embu` vs. Embu das Artes, `santana do livramento` vs. Sant'Ana do Livramento, `espigao do oeste` vs. Espigão D'Oeste, `santa isabel do para` vs. Santa Izabel do Pará) and, for several of the others, localities that are probably districts or neighborhoods of a municipality and not municipalities themselves.

**Decision:** keep the unmatched orders in the logistics metrics (they have state and freight data) and leave them out only of analyses that need municipality-level IBGE data, flagging them as `is_matched = false`. No manual fixes: the potential gain is small (under 1% of orders) and manual fixes are hard to audit. Matching quality is reported with each result that uses it.

## Known limitations

- The data covers 2016 to 2018 and does not describe the current market.
- A state's average freight depends on its product mix, so the analysis controls for category and weight.
- Reviews have response bias: not every customer leaves one.
- Territorial results describe regions, not individuals, and do not imply causality.
