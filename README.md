# E-commerce Sales Analytics — Olist Dataset

End-to-end analytics project on the Olist Brazilian e-commerce dataset (~96k delivered orders, 2016–2018). Covers data cleaning, KPI analysis, RFM customer segmentation, and a Power BI dashboard.

## Business Objective

Olist's revenue growth has been driven primarily by order volume. Whether that growth is **repeatable** — i.e., whether customers come back — is unknown. This analysis establishes a revenue and operations baseline, then segments customers by RFM to identify where retention investment would pay off.

**Target decision**: which customer segments warrant a win-back or loyalty campaign, and which operational issues (late delivery, payment friction) erode repeat business.

## Dataset

- **Source**: [Olist Brazilian E-commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- **Tables**: 9 (orders, order_items, customers, products, sellers, payments, reviews, geolocation, category_translation)
- **Date range**: 2016-09 to 2018-08 (purchase dates)
- **Scope**: 96,478 delivered orders, R$13.2M in delivered product revenue

## Method

1. **Data cleaning (SQL)**: staging tables, primary keys, null/duplicate checks, date-logic validation, category standardization.
2. **KPI analysis (SQL)**: revenue, order volume, monthly trend, top categories, AOV, geography, delivery performance, payment mix.
3. **RFM segmentation (Python/Pandas)**: recency, frequency, monetary scoring into customer segments.
4. **Dashboard (Power BI)**: KPI and RFM visuals.

**Revenue definition**: `SUM(order_items.price)` — product revenue, excluding freight. All revenue metrics filter to `order_status = 'delivered'`.

## Repo Structure

├── data/
│ ├── raw/ # source CSVs (gitignored)
│ └── processed/ # rfm_segments.csv, rfm_customers.csv
├── sql/
│ ├── 01_cleaning.sql
│ ├── 02_kpi_queries.sql
│ └── 03_rfm.sql
├── scripts/
│ ├── import_data.py
│ └── rfm_analysis.py
├── dashboards/
│ ├── dashboard.png
│ └── rfm_segments.png
└── README.md

## Data Quality Findings

| Table          | Issue                                             | Affected rows | Treatment                                                 |
| -------------- | ------------------------------------------------- | ------------- | --------------------------------------------------------- |
| orders         | approval timestamp after carrier handoff          | 1,359 (1.4%)  | Excluded from duration metrics; traced to boleto payments |
| orders         | carrier handoff after customer delivery           | 23            | Excluded from duration metrics                            |
| orders         | delivered but no approval timestamp               | 14            | All boleto payments — documented                          |
| orders         | null approval timestamp                           | 160           | Filtered in approval analysis                             |
| orders         | estimated delivery before purchase                | 0             | None needed                                               |
| order_reviews  | duplicate review_id (one review, multiple orders) | 814           | Composite PK (review_id, order_id)                        |
| order_reviews  | duplicate (review_id, order_id) pairs             | 0             | None needed                                               |
| products       | null category                                     | 610 (1.9%)    | Mapped to 'unknown' in products_clean                     |
| products       | null weight                                       | 2             | Left as NULL                                              |
| order_payments | undefined payment type                            | 3             | Excluded from payment analysis                            |
| order_payments | zero payment value                                | 9             | Excluded from payment analysis                            |

**Key cleaning insight**: the 14 delivered orders with no approval timestamp are all boleto payments. Boleto (Brazilian bank slip) payments are confirmed asynchronously, often after carrier handoff — which also explains the 1,359 "approval after carrier" rows. This is payment-method behavior, not a data error.

## Key Findings

- **R$13.2M in delivered product revenue across 96,478 orders**, with an average order value of **R$137.04**.
- **November 2017 was the seasonal peak**: 7,289 orders and R$987,765 in revenue — roughly 52% above October, consistent with Black Friday demand. 2018 settled into a stable ~6,000–7,000 orders/month at ~R$830k–975k revenue.
- **`health_beauty` is the top revenue category** (R$1.23M), but the revenue and volume rankings diverge: `bed_bath_table` leads on units sold (10,953), while `computers` generates R$218k from only 199 units (~R$1,099/unit). High-volume and high-value categories require different strategies.
- **Geographic concentration**: São Paulo accounts for R$5.07M — **38% of total revenue** — followed by Rio de Janeiro (R$1.76M) and Minas Gerais (R$1.55M). Northern states contribute under 1% each.
- **Delivery performance**: average delivery time is **12.5 days**, and **8.11% of delivered orders missed the estimated delivery date**.
- **Credit card dominates payments** (R$12.54M, 76,505 orders), with `boleto` second (R$2.87M, 19,784 orders). The boleto share explains the null payment-approval timestamps flagged in the data quality section.

## RFM Segmentation

Customers were scored on recency (days since last purchase, measured against the dataset's max purchase date) and monetary value (total product spend), with a repeat-buyer flag for frequency. Segmentation rules are documented in `scripts/rfm_analysis.py`.

**Repeat purchase rate: 3.00%** — only 2,801 of 93,358 customers made more than one purchase.

| Segment                      | Customers | % Customers | Revenue (R$) | % Revenue | Avg Spend (R$) |
| ---------------------------- | --------- | ----------- | ------------ | --------- | -------------- |
| One-time — High Value Recent | 14,452    | 15.48%      | 3,870,315    | 29.27%    | 267.80         |
| One-time — High Value Lapsed | 13,646    | 14.62%      | 3,795,589    | 28.71%    | 278.15         |
| One-time — Lapsed            | 40,687    | 43.58%      | 3,614,535    | 27.34%    | 88.84          |
| One-time — Recent            | 21,772    | 23.32%      | 1,212,650    | 9.17%     | 55.70          |
| Repeat — Active              | 1,209     | 1.30%       | 326,651      | 2.47%     | 270.18         |
| Repeat — Lapsed              | 988       | 1.06%       | 243,556      | 1.84%     | 246.51         |
| Repeat — Other               | 604       | 0.65%       | 158,202      | 1.20%     | 261.92         |

**The retention problem in one table**: 30.1% of customers — one-time buyers who spent ~R$270 each — account for 58.0% of revenue. The genuinely loyal segment is 3.0% of customers and 5.5% of revenue. Loyalty here is not a function of spend: active repeat buyers average R$270, essentially the same as high-value one-time buyers. Olist acquires high-spending customers successfully but does not retain them.

![RFM revenue share](dashboards/rfm_segments.png)

## Dashboard

![Olist analytics dashboard](dashboards/dashboard.png)
