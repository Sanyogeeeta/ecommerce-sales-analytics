-- Olist KPI Queries

-- Q1: Total delivered revenue and delivered order count
-- Baseline numbers. What did the business actually earn,
-- and from how many delivered orders?

select * from orders_staging;
select * from customers_staging;
select * from order_items_staging;
select * from order_payments_staging;
select * from order_reviews_staging;
select * from products_clean;


select round(sum(oi.price),2) as total_revenue,
       count(distinct o.order_id) as delivered_order_count
from orders_staging o join order_items_staging oi on o.order_id = oi.order_id
where o.order_status = 'delivered';

-- Q2: Average order value (AOV)
-- Total delivered revenue / distinct delivered orders.
-- One number summarizing the typical order size.

select round(sum(oi.price)/count(distinct o.order_id),2) as AOV from orders o join order_items_staging oi 
on o.order_id = oi.order_id
where o.order_status = 'delivered';

-- Q3: Monthly revenue and order volume trend
-- Group delivered orders by month. Are there seasonal
-- spikes (e.g., Black Friday Nov)? Which months lag?
select date_format(o.order_purchase_timestamp, '%Y-%m') as month,count(distinct o.order_id) as orders,round(sum(oi.price), 2) as revenue
from orders_staging o
join order_items_staging oi on o.order_id = oi.order_id
where o.order_status = 'delivered'
group by date_format(o.order_purchase_timestamp, '%Y-%m')
order by month;


-- Q4: Top 10 product categories by revenue
-- Which categories drive the business? Which are
-- high-volume but low-revenue?
select p.product_category_english,round(sum(ois.price),2) as total_revenue,count(ois.order_item_id) as units_sold,
count(distinct ois.order_id) as orders
from products_clean p join order_items_staging ois
	on p.product_id=ois.product_id join orders_staging os
	on ois.order_id=os.order_id 
where os.order_status = 'delivered'
group by p.product_category_english
order by total_revenue desc;


-- Q5: Revenue and order volume by customer state
-- Join orders -> customers. Which regions dominate?
-- Where is there untapped potential?

select c.customer_state,count(distinct o.order_id) as orders,round(sum(ois.price),2) as total_revenue
from customers_staging c join orders_staging o
	on c.customer_id=o.customer_id join order_items_staging ois
	on o.order_id=ois.order_id
where o.order_status='delivered'
group by c.customer_state
order by total_revenue desc;

-- Q6: Average delivery time (days from purchase to delivery)
-- Exclude rows where delivery date is NULL or where
-- carrier_date > customer_date (23 known bad timestamps).
-- Optionally break down by state or month.

select AVG(DATEDIFF(order_delivered_customer_date,order_purchase_timestamp)) as 'average_delivery_time'
from orders_staging where (order_status='delivered') and (order_delivered_customer_date is not null) and 
						(order_delivered_customer_date>order_delivered_carrier_date);

-- Q7: Late delivery rate
-- Share of delivered orders that missed the estimate.
-- Operational health metric.

with latedelivery as
(select  sum(case when (order_delivered_customer_date > order_estimated_delivery_date) then 1 else 0 end) as late_deliveries,count(*) as total_deliveries from orders_staging where order_status='delivered' and order_delivered_customer_date IS NOT NULL)
select round((late_deliveries/total_deliveries)*100,2) as late_delivery_rate from latedelivery;

-- Q8: Payment type distribution by revenue and order count
-- Join orders -> order_payments. Exclude
-- payment_type = 'not_defined' and payment_value = 0


select ops.payment_type,round(sum(ops.payment_value),2) as total_revenue,count(distinct o.order_id) as num_orders
from orders_staging o join order_payments_staging ops
on o.order_id=ops.order_id
where (ops.payment_type<>'not_defined' and ops.payment_value!=0)
group by ops.payment_type;