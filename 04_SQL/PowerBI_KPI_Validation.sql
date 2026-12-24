WITH d AS (
  SELECT DISTINCT order_id FROM ecommerce.orders
  WHERE order_status = 'delivered'
), k AS (
  SELECT COUNT(*) AS n,
    (SELECT COUNT(DISTINCT order_id) FROM ecommerce.orders) AS orders_n,
    (SELECT COUNT(DISTINCT customer_unique_id) FROM ecommerce.customers) AS buyers,
    (SELECT SUM(price) FROM ecommerce.order_items JOIN d USING(order_id)) AS sales,
    (SELECT SUM(freight_value) FROM ecommerce.order_items JOIN d USING(order_id)) AS freight,
    (SELECT SUM(payment_value) FROM ecommerce.payments JOIN d USING(order_id)) AS paid
  FROM d
), m AS (
  SELECT 1 AS id, 'Delivery %' AS metric,
  ROUND(100.0*n/NULLIF(orders_n,0),2) AS result, 97.02 AS target FROM k
  UNION ALL SELECT 2,'Sales (M)',ROUND(sales/1000000,2),13.22 FROM k
  UNION ALL SELECT 3,'Orders (K)',ROUND(orders_n/1000,0),99 FROM k
  UNION ALL SELECT 4,'Customers (K)',ROUND(buyers/1000,0),96 FROM k
  UNION ALL SELECT 5,'AOV',ROUND(sales/NULLIF(n,0),2),137.04 FROM k
  UNION ALL SELECT 6,'Freight (M)',ROUND(freight/1000000,2),2.20 FROM k
  UNION ALL SELECT 7,'Payments (M)',ROUND(paid/1000000,2),15.42 FROM k
)
SELECT metric, result, target,
CASE WHEN result IS NULL THEN 'NO DATA'
     WHEN result=target THEN 'MATCH'
     ELSE 'CHECK' END AS display_check
FROM m ORDER BY id;
