# Olist E-Commerce Analytics: from business questions to insights

An end-to-end analytics project on a real marketplace dataset (about 100,000 orders, 2016–2018): business requirements, SQL star schema, Python ETL, KPI queries, a 3-page Power BI dashboard, and written recommendations.

Data: [Olist Brazilian E-Commerce Public Dataset](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (real, anonymized). Download it and place the CSVs next to the scripts. CSVs are not stored in this repo.

**Tools:** MySQL 8, Python (pandas, SQLAlchemy), Power BI (DAX), Markdown (BRD)

## Business problem
Management wants to know where revenue comes from, whether delivery performance is hurting customer satisfaction, and whether customers come back. The full requirements are in [docs/BRD.md](docs/BRD.md) (8 business questions, KPI definitions, user stories, UAT cases).

## Pipeline
1. `00_profile_olist.py`: profiles every CSV (rows, columns, nulls).
2. `01_schema.sql`: creates the `olist_dw` star schema (dim_date, dim_customer, dim_seller, dim_product, fact_orders, fact_order_items).
3. `02_etl_load_staging.py`: data quality checks, type cleaning, loads `stg_*` tables and verifies row counts.
4. `03_transform.sql`: loads the star schema from staging and reconciles counts.
5. `04_kpi_queries.sql`: 10 KPI queries (Q1–Q10) answering the business questions.
6. `05_export_for_powerbi.py`: exports the 6 model tables for Power BI.

## Data quality findings (raw data)
| Check | Result | Handling |
|---|---|---|
| Duplicate order_id | 0 | none needed |
| Delivered orders with no delivered date | 8 | excluded from delivery metrics |
| Non-delivered orders that have a delivered date | 6 | flagged, not used in delivery metrics |
| Order items with no matching order | 0 | none needed |
| Products with no category | 610 | labelled as unknown category |
| Orders with more than one review | 547 | one review per order used |
| Orders with no review | 768 | in revenue, excluded from review average |

## Dashboard
**Sales**
![Sales](./page1_sales.png)

**Delivery**
![Delivery](./page2_delivery.png)

**Customers**
![Customers](./page3_customers.png)

## Key findings
Revenue and orders exclude canceled and unavailable orders. Total revenue 13.49M across 98,207 orders.

1. **Late delivery strongly hurts satisfaction.** Late orders average a review score of 2.27 versus 4.29 for on-time orders (6,381 late vs 89,443 on-time orders with a review). The score falls with delay: 4.29 (on time), 3.29 (1–3 days late), 2.11 (4–7 days), 1.70 (more than 7 days).
2. **Delivery performance is uneven by region and period.** Amazonas averages 26.4 days (97.2% on time) and Alagoas 24.5 days with only 78.6% on time, while São Paulo averages 8.7 days. On-time rate dipped to 87.6% in Nov 2017, 85.9% in Feb 2018 and 81.0% in Mar 2018.
3. **Revenue is spread across many categories, but concentrated geographically.** Top 5 categories make 39.8% of revenue and the top 10 make 62.4% (health_beauty is the largest at 9.3%). São Paulo is by far the largest state by revenue and customers.
4. **Repeat purchase is very low.** Only 2,801 of 93,358 customers (3.00%) bought again. Even customers whose first order arrived on time repeat only 3.03% of the time.
5. **Late first delivery lowers repeat slightly.** 3.03% repeat after an on-time first order vs 2.53% after a late one (about 0.5 percentage points lower, p ≈ 0.02). The effect is real but small, so fixing delivery alone will not fix retention.
6. **Payments and sellers.** Credit card is 78.3% of payment value and boleto 17.9%. The top 10 sellers account for about 13.2% of revenue, so there is no heavy seller dependence.

## Recommendations
See [docs/BRD.md](docs/BRD.md) section 12 for the full table (finding, supporting number, action).

## Data cautions
- 2016-09, 2016-12 and 2018-09 contain very few orders; the dashboard is limited to Jan 2017 – Aug 2018 so edge months do not distort trends.
- On-time % compares delivery with the promised estimated date, so it depends on how realistic that date is.
- Review score versus delay is a correlation; other factors (product, seller) can also affect the score.
- The dataset has no cost data, so profit cannot be calculated; revenue is item price (freight shown separately).
- The customer_unique_id is used to identify repeat customers, since customer_id changes per order.

## How to run
1. Create MySQL database and run `01_schema.sql`.
2. Set `DB_URL` and `OLIST_DIR`, then `python 02_etl_load_staging.py`.
3. Run `03_transform.sql`, then `04_kpi_queries.sql`.
4. `python 05_export_for_powerbi.py`, then load `powerbi_data/*.csv` in Power BI and create the relationships and measures described in the BRD.
