-- Olist Data Cleaning
-- 
-- Approach:
--   1. Raw tables are never mutated. All cleaning is done in
--      *_staging tables created via CREATE TABLE ... LIKE.
--   2. Category remappings (applied to category_translation_staging):
--        home_appliances_2        -> home_appliances        (numbered suffix)
--        home_comfort_2           -> home_comfort           (numbered suffix)
--        home_confort             -> home_comfort           (misspelling)
--        costruction_tools_garden -> construction_tools_garden (misspelling)
--        costruction_tools_tools  -> construction_tools_tools  (misspelling)
--   3. Data quality findings are quantified in the summary
--      query at the bottom of this file.

create database olist;

use olist;

show databases;

show tables;

-- create staging tables

create table category_translation_staging
like category_translation;

insert into category_translation_staging
select * from category_translation;

-- Orders
DROP TABLE IF EXISTS orders_staging;
CREATE TABLE orders_staging LIKE orders;
INSERT INTO orders_staging SELECT * FROM orders;

-- Order items
DROP TABLE IF EXISTS order_items_staging;
CREATE TABLE order_items_staging LIKE order_items;
INSERT INTO order_items_staging SELECT * FROM order_items;

-- Customers
DROP TABLE IF EXISTS customers_staging;
CREATE TABLE customers_staging LIKE customers;
INSERT INTO customers_staging SELECT * FROM customers;

-- Products
DROP TABLE IF EXISTS products_staging;
CREATE TABLE products_staging LIKE products;
INSERT INTO products_staging SELECT * FROM products;

-- Sellers
DROP TABLE IF EXISTS sellers_staging;
CREATE TABLE sellers_staging LIKE sellers;
INSERT INTO sellers_staging SELECT * FROM sellers;

-- Order payments (no single PK — composite)
DROP TABLE IF EXISTS order_payments_staging;
CREATE TABLE order_payments_staging LIKE order_payments;
INSERT INTO order_payments_staging SELECT * FROM order_payments;

-- Order reviews
DROP TABLE IF EXISTS order_reviews_staging;
CREATE TABLE order_reviews_staging LIKE order_reviews;
INSERT INTO order_reviews_staging SELECT * FROM order_reviews;

-- Geolocation
DROP TABLE IF EXISTS geolocation_staging;
CREATE TABLE geolocation_staging LIKE geolocation;
INSERT INTO geolocation_staging SELECT * FROM geolocation;

ALTER TABLE orders_staging ADD PRIMARY KEY (order_id(191));
ALTER TABLE customers_staging ADD PRIMARY KEY (customer_id(191));
ALTER TABLE products_staging ADD PRIMARY KEY (product_id(191));
ALTER TABLE sellers_staging ADD PRIMARY KEY (seller_id(191));
ALTER TABLE category_translation_staging ADD PRIMARY KEY (product_category_name(191));
ALTER TABLE order_items_staging ADD PRIMARY KEY (order_id(191), order_item_id);
ALTER TABLE order_payments_staging ADD PRIMARY KEY (order_id(191), payment_sequential);

SELECT review_id, COUNT(*) AS n
FROM order_reviews_staging
GROUP BY review_id
HAVING n > 1
ORDER BY n DESC
LIMIT 20;

-- How many review_id values repeat?
SELECT COUNT(*) AS total_rows,
       COUNT(DISTINCT review_id) AS distinct_review_ids,
       COUNT(*) - COUNT(DISTINCT review_id) AS duplicate_rows
FROM order_reviews_staging;

ALTER TABLE order_reviews_staging 
    ADD PRIMARY KEY (review_id(191), order_id(191));

-- data cleaning

-- Table: Category translation

select * from category_translation;

select * from category_translation_staging;
-- check null

select * from category_translation_staging where product_category_name_english is NULL;

select * from category_translation_staging where product_category_name is NULL;

-- check duplicates

with duplicates as
(select *,row_number() over(partition by product_category_name,product_category_name_english) as rno
from category_translation_staging)
select * from duplicates where rno>1;

select distinct product_category_name_english from category_translation_staging
order by product_category_name_english;

-- standardize value
update category_translation_staging
set product_category_name_english="home_appliances"
where product_category_name_english like "home_appliances%";

update category_translation_staging
set product_category_name_english="home_comfort"
where product_category_name_english like "home_comfort%";

update category_translation_staging
set product_category_name_english="home_comfort"
where product_category_name_english = "home_confort";


update category_translation_staging
set product_category_name_english="construction_tools_garden"
where product_category_name_english="costruction_tools_garden";

update category_translation_staging
set product_category_name_english="construction_tools_tools"
where product_category_name_english="costruction_tools_tools";

select product_category_name_english from category_translation_staging
where product_category_name_english<>(trim(product_category_name_english));

-- Table: Customers

select * from customers;

select * from customers_staging;

-- check null value
select * from customers_staging where customer_id is null;
select * from customers_staging where customer_unique_id is null;
select * from customers_staging where customer_zip_code_prefix is null;
select * from customers_staging where customer_city is null;
select * from customers_staging where customer_state is null;

-- check duplicates
with duplicates as 
(select *,row_number() over(partition by customer_id,customer_unique_id ,customer_zip_code_prefix,customer_city,customer_state) as rnk
from customers_staging)
select * from duplicates where rnk>1;

-- standardize
select distinct customer_unique_id,count(customer_id) as num from customers_staging 
group by customer_unique_id
order by 2 desc;

select distinct customer_id,count(customer_unique_id) as num from customers_staging 
group by customer_id
order by 2 desc;

select distinct customer_zip_code_prefix from customers_staging;

select distinct customer_city from customers_staging
order by 1 asc;

select distinct  customer_state from customers_staging;

select distinct customer_state,customer_city from customers_staging
order by 2;

-- Table: geolocation

select * from geolocation;

select * from geolocation_staging;

select * from geolocation_staging where geolocation_zip_code_prefix is null;
select * from geolocation_staging where geolocation_lat is null;
select * from geolocation_staging where geolocation_lng is null;
select * from geolocation_staging where geolocation_city is null;
select * from geolocation_staging where geolocation_state is null;

with duplicates as 
(select *,row_number() over(partition by geolocation_zip_code_prefix,geolocation_lat,geolocation_lng,geolocation_city,geolocation_state) as rno
from geolocation_staging)
select * from duplicates where rno>1
order by rno desc;

select distinct geolocation_state,geolocation_city from geolocation_staging
order by geolocation_city asc;
-- observation: many states have the city with same name


-- Table: Order Items

select * from order_items;

select * from order_items_staging;

select * from order_items_staging where order_id is null;
select * from order_items_staging where order_item_id is null;
select * from order_items_staging where (product_id is NULL);
select * from order_items_staging o where not exists (select 1 from products p where p.product_id=o.product_id);
select * from order_items_staging where seller_id is null;
select * from order_items_staging o where not exists (select 1 from sellers s where s.seller_id=o.seller_id);
select * from order_items_staging where shipping_limit_date is null;
select shipping_limit_date from order_items;
select * from order_items_staging where price is null;
select * from order_items_staging where freight_value is null;

with duplicates AS 
(select *,row_number() over(partition by order_id,order_item_id,product_id,seller_id,shipping_limit_date,price,freight_value) as rno
from order_items_staging)
select * from duplicates where rno>1;


-- Table: Order payments

select * from order_payments_staging;
select * from order_payments_staging where order_id is null;
select * from order_payments_staging where payment_sequential is null;
select * from order_payments_staging where payment_type is null;
select * from order_payments_staging where payment_installments is null;
select * from order_payments_staging where payment_value is null; 

with duplicates AS
(select *,row_number() over(partition by order_id,payment_sequential ,payment_type ,payment_installments ,payment_value ) as r_no
from order_payments_staging)
select * from duplicates where r_no>1;

select distinct payment_type,count(*) as no from order_payments_staging
group by payment_type;

select * from order_payments_staging where payment_type="not_defined";
-- observation the not defined orders have payment value as 0 

select distinct payment_installments from order_payments_staging
order by 1;

-- Table: Order reviews

select * from order_reviews_staging;
select * from order_reviews_staging where review_id is null;
select * from order_reviews_staging where order_id is null;
select * from order_reviews_staging r where not exists
(select 1 from orders_staging o where o.order_id=r.order_id);
select * from order_reviews_staging where review_score is null;
select * from order_reviews_staging where review_comment_title is null;
select * from order_reviews_staging where review_comment_message is null;

with duplicates AS 
(select *,row_number() over(partition by review_id,order_id,review_score,review_comment_title,review_comment_message) as rno
from order_reviews_staging)
select * from duplicates where rno>1;

select distinct review_score from order_reviews_staging;
select distinct review_comment_title from order_reviews_staging;
select distinct review_comment_message from order_reviews_staging;

-- Table: Ordrs

select * from orders_staging;

select * from orders_staging where order_id is null;
select * from orders_staging where customer_id is null;
select * from orders_staging where order_status is null;
select * from orders_staging where (order_approved_at is null);
-- need to know why delived or created status order have approaved time null?

select * from orders_staging where order_delivered_carrier_date is null;
select * from orders_staging where order_purchase_timestamp is null;
select * from orders_staging where order_estimated_delivery_date is null;
select * from orders_staging where order_delivered_customer_date is null;

with duplicates as 
(select *,row_number() over(partition by order_id,customer_id,order_status,order_purchase_timestamp,
order_approved_at,order_delivered_carrier_date,order_delivered_customer_date,order_estimated_delivery_date) as rno
from orders_staging)
select * from duplicates where rno>1;

select distinct order_status from orders_staging;

-- Table: products

select * from products_staging;

select * from products_staging where product_id is null;
select * from products_staging where product_category_name is null; -- null value w
select * from products_staging where product_name_lenght is null;-- null value exists how to handlw it shall i remove these rows i mean delete?
select * from products_staging where product_description_lenght is null;-- null value exists how to handlw it shall i remove these rows i mean delete?
select * from products_staging where product_photos_qty is null;-- null value exists how to handlw it shall i remove these rows i mean delete?
select * from products_staging where product_weight_g is null;-- 2 rows
select * from products_staging where product_length_cm is null;-- 2 rows
select * from products_staging where product_width_cm is null;-- 2 rows
select * from products_staging where product_height_cm is null;-- 2 rows

-- product with id 5eb564652db742ff8f28759cd8d2652a has null values in all others columns shall i delete it in original table itself or create staging table

with duplicates as
(select * ,row_number() over(partition by product_id,product_category_name,product_name_lenght,product_description_lenght,
product_photos_qty,product_weight_g,product_length_cm,product_width_cm, product_height_cm) as rno
from products_staging)
select * from duplicates where rno>1;

-- Table: sellers

select * from sellers_staging;

select * from sellers_staging where seller_id is null;
select * from sellers_staging where seller_zip_code_prefix is null;
select * from sellers_staging where seller_city is null;
select * from sellers_staging where seller_state is null;

with duplicates AS 
(select *,row_number() over(partition by seller_id,seller_zip_code_prefix,seller_city,seller_state) as rno
from sellers_staging)
select * from duplicates where rno>1;


-- data quality check

-- Negative values
select * from order_items_staging where price<0;
select * from order_items_staging where freight_value<0;
select * from order_payments_staging where payment_value < 0;
select * from order_payments_staging where payment_installments = 0;-- 2 rows? payment value is >0 and mode is credit card!
select * from products_staging where product_weight_g <= 0; -- 4 rows category cama_mesa_banho

-- Date logic

select order_purchase_timestamp,
order_approved_at,order_delivered_carrier_date,
order_delivered_customer_date,order_estimated_delivery_date
from orders_staging;

select * from orders_staging where order_purchase_timestamp>order_approved_at;

select 'estimated_delivery < purchase' as check_name, count(*) as n from orders_staging 
where order_estimated_delivery_date < order_purchase_timestamp;

select 'approval > carrier handoff',count(*) as n from orders_staging
where order_approved_at is not null
  and order_delivered_carrier_date is not null
  and order_approved_at > order_delivered_carrier_date;-- 1,350 is count
  
select payment_installments from order_payments_staging where order_id in (
select order_id from orders_staging
where order_approved_at is not null
  and order_delivered_carrier_date is not null
  and order_approved_at > order_delivered_carrier_date);-

select 'carrier > customer delivery',count(*) from orders_staging
where order_delivered_carrier_date is not null
 and order_delivered_customer_date is not null
 and order_delivered_carrier_date > order_delivered_customer_date; --23 rows

select * from order_payments_staging where order_id in 
(select order_id from orders_staging
where order_delivered_carrier_date is not null
 and order_delivered_customer_date is not null
 and order_delivered_carrier_date > order_delivered_customer_date);

select 'approved null but delivered', count(*) from orders_staging
where order_status = 'delivered' and order_approved_at is null; -- 14 rows

select * from order_payments_staging where order_id in (
select order_id from orders_staging
where order_status = 'delivered' and order_approved_at is null);-- all these payments are made by boleto..

-- Order status distribution
select order_status, count(*) AS n from orders_staging
group by order_status order by n desc;

-- Review score distribution
select review_score, count(*) AS n from order_reviews_staging
group by review_score order by review_score desc;


-- Products incomplete
select count(*) as products_with_null_category
from products_staging WHERE product_category_name IS NULL;-- 610 rows

select count(*) as products_fully_null from products_staging
where product_category_name is null
  and product_weight_g is null
  and product_length_cm is null; -- 1 row

-- Orphan product check
select count(*) as order_items_for_orphan
from order_items_staging
WHERE product_id = '5eb564652db742ff8f28759cd8d2652a'; -- 17

-- data quality summary

select 'orders' as table_name, 'null_approved_at' as issue, count(*) AS n
from orders_staging WHERE order_approved_at IS NULL
union all
select 'orders', 'approval_after_carrier', count(*)
from orders_staging WHERE order_approved_at > order_delivered_carrier_date
union all
select 'orders', 'carrier_after_delivery', count(*)
from orders_staging
where order_delivered_carrier_date > order_delivered_customer_date
union all
select 'orders', 'estimated_before_purchase', count(*)
from orders_staging
WHERE order_estimated_delivery_date < order_purchase_timestamp
union all
SELECT 'orders', 'delivered_no_approval', count(*)
from orders_staging
WHERE order_status = 'delivered' AND order_approved_at IS NULL
union all
SELECT 'products', 'null_category', count(*)
from products_staging WHERE product_category_name IS NULL
union all
SELECT 'products', 'null_weight', count(*)
from products_staging WHERE product_weight_g IS NULL
union all
SELECT 'order_payments', 'not_defined_type', count(*)
from order_payments_staging WHERE payment_type = 'not_defined'
union all
SELECT 'order_payments', 'zero_value', count(*)
from order_payments_staging WHERE payment_value = 0
union all
SELECT 'order_reviews', 'duplicate_review_id', count(*) - count(distinct review_id)
from order_reviews_staging
union all
SELECT 'order_reviews', 'duplicate_review_order_pair', count(*) - count(DISTINCT review_id, order_id)
from order_reviews_staging
order by table_name, issue;

DROP TABLE IF EXISTS products_clean;
CREATE TABLE products_clean AS
SELECT
    p.product_id,
    p.product_category_name AS raw_category,
    COALESCE(cts.product_category_name_english, 'unknown') AS product_category_english,
    p.product_weight_g, p.product_length_cm,
    p.product_height_cm, p.product_width_cm,
    CASE WHEN p.product_category_name IS NULL THEN 1 ELSE 0 END AS is_category_missing
FROM products_staging p
LEFT JOIN category_translation_staging cts
    ON p.product_category_name = cts.product_category_name;

ALTER TABLE products_clean ADD PRIMARY KEY (product_id(191));

SELECT 
  (SELECT ROUND(SUM(price),2) FROM order_items_staging) AS revenue_raw,
  (SELECT ROUND(SUM(oi.price),2) FROM order_items_staging oi 
   JOIN products_clean pc ON oi.product_id = pc.product_id) AS revenue_after_join;