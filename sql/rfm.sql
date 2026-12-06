--rfm anaylsis

drop table if exists rfm;

create table rfm as
(select c.customer_unique_id,
max(o.order_purchase_timestamp) as recent_purchase_at,
count(distinct o.order_id) as orders,
round(sum(oi.price),2) as total_spent
from customers_staging c join orders_staging o
	 on c.customer_id=o.customer_id join order_items_staging oi
	 on o.order_id=oi.order_id
where o.order_status='delivered'
group by c.customer_unique_id);

select * from rfm;

select count(*) from rfm
UNION all
select count(distinct customer_unique_id) from customers_staging c join orders_staging o on c.customer_id=o.customer_id where o.order_status='delivered'

select sum(total_spent) from rfm;

SELECT COUNT(*), SUM(orders > 1), ROUND(SUM(orders > 1)*100.0/COUNT(*), 2) FROM rfm;