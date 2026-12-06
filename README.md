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
