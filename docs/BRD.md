# Business Requirements Document: Olist E-Commerce Performance Analytics

| | |
|---|---|
| Author | Hardik Kumar |
| Dataset | Olist Brazilian E-Commerce Public Dataset (Kaggle), ~99k orders, Sep 2016 to Oct 2018 |
| Status | Draft v1 |

## 1. Background and problem statement
Olist connects small sellers to large Brazilian marketplaces. Management wants a single, trusted view of sales, delivery
performance and customer satisfaction, so they can find out where growth and customer complaints come from.
Today the data sits in nine separate tables and cannot answer cross-cutting questions (for example, "does late delivery lower reviews?").

## 2. Objectives
1. Build a clean, analysis-ready data model (star schema) from the raw tables.
2. Define and publish the KPIs management cares about.
3. Deliver a dashboard and a short list of data-backed recommendations.

## 3. Stakeholders
| Stakeholder | Interest |
|---|---|
| Head of Sales / Marketplace | Revenue trend, top categories, seller concentration |
| Head of Logistics | On-time delivery, delivery time by region |
| Customer Experience Manager | Review scores and what drives low scores |
| Finance | Revenue and payment mix |

## 4. Scope
**In scope:** orders, items, payments, reviews, customers, sellers, products (2016-2018). Batch load, not real time.
**Out of scope:** marketing spend, returns/refunds, review text (Portuguese comments), geolocation analysis, predictive models.

## 5. Business questions
| # | Question | Answered by |
|---|---|---|
| BQ1 | How are orders and revenue trending month by month, and how fast are they growing? | SQL Q1, Q2 |
| BQ2 | How reliable is delivery, and has it changed over time? | Q3 |
| BQ3 | Does late delivery lower customer review scores, and by how much? | Q4, Q5 |
| BQ4 | Which categories drive revenue, and how concentrated is it? | Q6 |
| BQ5 | How many customers come back to buy again? | Q7 |
| BQ6 | Which states have the slowest delivery? | Q8 |
| BQ7 | How do customers pay? | Q9 |
| BQ8 | How dependent are we on a few sellers? | Q10 |

## 6. KPI definitions
| KPI | Definition |
|---|---|
| Revenue | Sum of item prices (freight excluded) for orders not canceled or unavailable |
| Orders | Count of distinct orders, same status filter |
| Average order value (AOV) | Revenue / Orders |
| Delivery days | Days from purchase to customer delivery (delivered orders with a delivered date) |
| On-time delivery % | Delivered orders where delivery date is not after the estimated date / delivered orders |
| Avg review score | Mean review score (1-5); if an order has several reviews, they are averaged per order first |
| Repeat customer % | Customers (customer_unique_id) with more than one delivered order / all customers with a delivered order |

## 7. Functional requirements (user stories)
| ID | User story | Acceptance criteria |
|---|---|---|
| US1 | As Head of Sales, I want monthly revenue, orders and AOV so I can track growth. | Dashboard shows a monthly trend; totals match SQL Q1. |
| US2 | As Head of Sales, I want top categories by revenue and share. | Top 10 categories shown with share %; matches Q6. |
| US3 | As Head of Logistics, I want on-time delivery % by month. | Line chart by month; matches Q3. |
| US4 | As Head of Logistics, I want average delivery days by customer state. | Map or bar chart by state; states with fewer than 100 orders excluded. |
| US5 | As Customer Experience Manager, I want review score for late vs on-time orders. | Both values shown side by side; matches Q4. |
| US6 | As Customer Experience Manager, I want review score by delay bucket. | Four buckets shown; matches Q5. |
| US7 | As Finance, I want the payment type mix. | Share by payment type; matches Q9. |
| US8 | As any user, I want to filter the dashboard by year and order status. | Slicers filter all visuals on the page. |

## 8. Non-functional requirements
- Data refresh: manual batch run of the ETL scripts.
- Data quality: row counts reconcile between staging and warehouse; the data quality report is saved with each run.
- Performance: dashboard pages load in a few seconds on the full dataset.

## 9. Assumptions and constraints
- Dataset is anonymized public data; company and partner names are masked.
- Review comments are free text in Portuguese and are not used.
- Orders with multiple reviews are averaged.

## 10. Data quality findings
| Check | Result | Handling |
|---|---|---|
| Duplicate order_id | 0 | none needed |
| Delivered orders with no delivered date | 8 | excluded from delivery metrics |
| Delivered before purchase | 0 | none needed |
| Non-delivered orders with a delivered date | 6 | flagged, not used in delivery metrics |
| Order items with no matching order | 0 | none needed |
| Products with no category | 610 | labelled as unknown category |
| Orders with more than one review | 547 | one review per order used |
| Orders with no review | 768 | kept in revenue, excluded from review average |

Row counts between staging and warehouse were reconciled and match (UAT T1).

## 11. UAT test cases
| ID | Test | Expected result |
|---|---|---|
| T1 | Row counts, staging vs warehouse (output of 03_transform.sql) | All pairs match |
| T2 | Dashboard total revenue vs SQL sum of item prices for non-canceled orders | Equal |
| T3 | Dashboard on-time % vs SQL Q3 for one month | Equal |
| T4 | Filter dashboard to one year | All visuals update; totals match SQL for that year |
| T5 | Order with no review (pick one) | Appears in revenue, excluded from average review score |
| T6 | Order with no delivered date | Excluded from delivery metrics, still in revenue if not canceled |

## 12. Findings and recommendations
| Finding (with number) | Recommendation |
|---|---|
| Late orders score 2.27 vs 4.29 for on-time; orders more than 7 days late score 1.70 | Agree delivery targets with logistics partners against the estimated date, and send proactive delay notifications 2 days before the promised date |
| On-time % fell to 87.6% (Nov 2017), 85.9% (Feb 2018) and 81.0% (Mar 2018); slow states such as AL (78.6% on time, 24.5 days) and AM (26.4 days) | Plan extra carrier capacity before peak months, and review carriers and realistic delivery estimates for slow states |
| Top 5 categories are 39.8% of revenue (health_beauty 9.3%); São Paulo leads revenue and customers | Prioritise stock and campaigns for top categories; test marketing in under-served states |
| Only 3.00% of customers repeat; even after an on-time first order only 3.03% do | Add a retention programme: a time-limited coupon or points plus a follow-up message after delivery |
| Repeat is 2.53% after a late first order vs 3.03% after on-time (p ≈ 0.02) | Treat delivery as one factor in retention, not the only one; track repeat rate by first-order delivery status monthly |

**Limitations:** no cost data (no profit), edge months excluded, correlation is not proof of cause.
