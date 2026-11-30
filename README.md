# Olist E-Commerce Analytics

An end-to-end E-Commerce Analytics project built using SQL, Python, ETL, and Power BI to analyze sales performance, customer behavior, delivery operations, and business KPIs.

## 📌 Business Problem

E-commerce businesses generate large volumes of transactional, customer, product, payment, and delivery data. However, raw operational data alone does not provide clear visibility into business performance.

This project transforms raw Olist e-commerce data into structured analytical datasets and interactive Power BI dashboards to answer key business questions related to:

- Sales performance
- Customer behavior
- Product/category performance
- Delivery performance
- Customer satisfaction
- Geographic performance
- Revenue and order trends

## 🎯 Project Objectives

The key objectives of this project are:

1. Analyze overall sales and revenue performance.
2. Identify high-performing product categories.
3. Analyze customer purchasing behavior.
4. Measure delivery performance and delays.
5. Analyze customer review ratings.
6. Identify regional sales patterns.
7. Build business KPIs for management reporting.
8. Provide actionable business recommendations.

## 🛠️ Tools & Technologies

- Python
- SQL
- PostgreSQL / SQL Database
- Power BI
- Excel / CSV
- ETL
- Data Cleaning
- Data Transformation
- Data Modeling
- KPI Analysis
- Business Analysis

## 🔄 Project Architecture

Raw Olist Data
        ↓
Data Profiling
        ↓
Data Cleaning
        ↓
Staging Tables
        ↓
Data Transformation
        ↓
Analytical Tables
        ↓
KPI Queries
        ↓
Power BI Dataset
        ↓
Interactive Dashboard
        ↓
Business Insights & Recommendations

## 📊 Data Pipeline

### 1. Data Profiling

Python was used to inspect:

- Dataset structure
- Missing values
- Duplicate records
- Data types
- Unique values
- Basic statistics

### 2. Database Schema

SQL was used to create structured tables for:

- Customers
- Orders
- Order Items
- Products
- Sellers
- Payments
- Reviews
- Geolocation

### 3. ETL

The ETL pipeline loads raw CSV data into staging tables before transformation.

### 4. Data Transformation

SQL transformations were performed to create analytics-ready datasets.

### 5. KPI Development

Business KPIs were calculated using SQL and prepared for Power BI reporting.

## 📈 Key Business KPIs

The project analyzes KPIs such as:

| KPI | Business Purpose |
|---|---|
| Total Revenue | Measures overall business performance |
| Total Orders | Measures sales volume |
| Total Customers | Measures customer base |
| Average Order Value | Measures average customer spending |
| Average Review Score | Measures customer satisfaction |
| Average Delivery Time | Measures logistics performance |
| On-Time Delivery % | Measures delivery reliability |
| Delayed Orders | Identifies logistics issues |
| Revenue by Category | Identifies high-performing categories |
| Revenue by Region | Identifies strong geographic markets |

## 📊 Power BI Dashboard

### Page 1 — Sales Performance

Focus areas:

- Revenue
- Orders
- Average Order Value
- Revenue trends
- Category performance
- Regional performance

![Sales Dashboard](page1_sales.png)

### Page 2 — Delivery Performance

Focus areas:

- Average delivery time
- Delivery delays
- On-time delivery
- Delivery performance by region
- Delivery trends

![Delivery Dashboard](page2_delivery.png)

### Page 3 — Customer Analysis

Focus areas:

- Customer distribution
- Customer reviews
- Review score
- Customer purchasing behavior
- Customer/geographic analysis

![Customer Dashboard](page3_customers.png)

## 🔎 Business Questions Answered

### Sales

- How much revenue is generated?
- Which categories generate the highest revenue?
- Which regions generate the most sales?
- How does revenue change over time?
- What is the average order value?

### Customers

- How many customers are active?
- Which regions have the highest customer concentration?
- What is the average review score?
- Which customer segments contribute more to revenue?

### Delivery

- What is the average delivery time?
- Which regions experience more delays?
- What percentage of orders are delivered on time?
- Is delivery performance affecting customer satisfaction?

## 💡 Key Business Insights

The analysis can be used to identify:

- High-performing product categories
- High-revenue geographic regions
- Delivery bottlenecks
- Customer satisfaction trends
- Underperforming business areas
- Opportunities for operational improvement

## 🚀 Business Recommendations

### 1. Improve Delivery Performance

Prioritize regions and sellers with consistently high delivery delays.

### 2. Focus on High-Performing Categories

Increase inventory availability and promotional activities for high-revenue categories.

### 3. Monitor Customer Satisfaction

Track review scores alongside delivery performance to identify service-quality issues.

### 4. Improve Regional Strategy

Use regional sales performance to optimize marketing, inventory, and logistics planning.

### 5. Monitor Business KPIs

Create regular management reports using revenue, orders, AOV, delivery performance, and customer satisfaction KPIs.

## 📂 Project Structure

```text
olist-ecommerce-analytics/
│
├── docs/
│
├── 00_profile_olist.py
├── 01_schema.sql
├── 02_etl_load_staging.py
├── 03_transform.sql
├── 04_kpi_queries.sql
├── 05_export_for_powerbi.py
│
├── page1_sales.png
├── page2_delivery.png
├── page3_customers.png
│
└── README.md
