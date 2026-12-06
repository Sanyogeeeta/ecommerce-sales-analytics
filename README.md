# E-commerce Sales Analytics — Olist Dataset

End-to-end analytics project on the Olist Brazilian e-commerce dataset (~100k orders, 2016–2018). Covers data cleaning, KPI analysis, RFM customer segmentation, and a Power BI dashboard.

## Business Problem

E-commerce businesses need to understand where revenue comes from, which customers are most valuable, and where operational issues (late delivery, payment failures) erode value. This project builds the analytical foundation to answer those questions.

## Dataset

- **Source**: [Olist Brazilian E-commerce](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce)
- **Tables**: 9 (orders, order_items, customers, products, sellers, payments, reviews, geolocation, category_translation)
- **Date range**: 2016-09 to 2018-10

## Data Quality Findings

| Table          | Issue                                             | Affected rows | Treatment                             |
| -------------- | ------------------------------------------------- | ------------- | ------------------------------------- |
| orders         | approval timestamp after carrier handoff          | 1,359 (1.4%)  | Excluded from duration metrics        |
| orders         | carrier handoff after customer delivery           | 23            | Excluded from duration metrics        |
| orders         | delivered but no approval timestamp               | 14            | All boleto payments — documented      |
| orders         | null approval timestamp                           | 160           | Filtered in approval analysis         |
| orders         | estimated delivery before purchase                | 0             | None needed                           |
| order_reviews  | duplicate review_id (one review, multiple orders) | 814           | Composite PK (review_id, order_id)    |
| order_reviews  | duplicate (review_id, order_id) pairs             | 0             | None needed                           |
| products       | null category                                     | 610 (1.9%)    | Mapped to 'unknown' in products_clean |
| products       | null weight                                       | 2             | Left as NULL                          |
| order_payments | undefined payment type                            | 3             | Excluded from payment analysis        |
| order_payments | zero payment value                                | 9             | Excluded from payment analysis        |
