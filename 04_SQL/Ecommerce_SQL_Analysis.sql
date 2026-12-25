-- Olist | Sales and delivery analysis
-- Ankit Gupta | MySQL 8
-- Run on a populated ecommerce database. Each numbered analysis is independent.
-- Queries 01-07 cover fulfilment. Queries 08-12 cover payments. Queries 13-21
-- cover customers and geography. Queries 22-25 cover products, sellers and sales.
-- The original one-time CSV setup is preserved as comments at the end.

USE ecommerce;

-- 01 | Count all orders by final status.
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;

-- 02 | Count orders by purchase month across all statuses.
SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY order_month;

-- 03 | Measure delivery time in completed 24-hour periods. Six cancelled orders have arrival dates.
SELECT
    COUNT(*) AS dated_deliveries,
    ROUND(AVG(TIMESTAMPDIFF(
        DAY, order_purchase_timestamp, order_delivered_customer_date
    )), 2) AS avg_delivery_days
FROM orders
WHERE order_status = 'delivered'
  AND order_purchase_timestamp IS NOT NULL
  AND order_delivered_customer_date IS NOT NULL;

-- 04 | Classify each order. A delivery on the promised calendar date counts as on time.
SELECT
    CASE
        WHEN order_status <> 'delivered'
            THEN 'Not Delivered'
        WHEN order_delivered_customer_date IS NULL
            OR order_estimated_delivery_date IS NULL
            THEN 'Unknown'
        WHEN DATE(order_delivered_customer_date)
            <= DATE(order_estimated_delivery_date)
            THEN 'On Time'
        ELSE 'Late'
    END AS delivery_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY delivery_status;

-- 05 | Find orders without an arrival timestamp, including orders marked delivered.
SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
WHERE order_delivered_customer_date IS NULL
GROUP BY order_status;

-- 06 | Calculate the on-time rate and average days late using the appropriate population for each.
WITH arrivals AS (
    SELECT DATEDIFF(order_delivered_customer_date, order_estimated_delivery_date) AS days_late
    FROM orders
    WHERE order_status = 'delivered'
      AND order_delivered_customer_date IS NOT NULL
      AND order_estimated_delivery_date IS NOT NULL
)
SELECT
    COUNT(*) AS dated_deliveries,
    SUM(CASE WHEN days_late <= 0 THEN 1 ELSE 0 END) AS on_time_orders,
    ROUND(100.0 * AVG(CASE WHEN days_late <= 0 THEN 1 ELSE 0 END), 2) AS on_time_delivery_rate,
    ROUND(AVG(CASE WHEN days_late > 0 THEN days_late END), 2) AS avg_days_late
FROM arrivals;

-- 07 | Measure cancellations as a share of all orders.
SELECT
    COUNT(*) AS total_orders,
    SUM(CASE
        WHEN order_status = 'canceled'
        THEN 1 ELSE 0
    END) AS canceled_orders,
    ROUND(
        100.0 * SUM(CASE
            WHEN order_status = 'canceled'
            THEN 1 ELSE 0
        END) / COUNT(*), 2
    ) AS cancellation_rate
FROM orders;

-- 08 | Measure payments per order across all statuses. Payment amounts can include freight.
SELECT
    COUNT(*) AS total_payment_records,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(
        SUM(payment_value) /
        NULLIF(COUNT(DISTINCT order_id), 0), 2
    ) AS avg_payment_per_order
FROM payments;

-- 09 | Compare payment methods and calculate their shares of delivered payment value.
WITH by_method AS (
    SELECT
        p.payment_type,
        COUNT(*) AS total_transactions,
        SUM(p.payment_value) AS total_payment_value,
        SUM(CASE WHEN o.order_status = 'delivered' THEN p.payment_value ELSE 0 END)
            AS delivered_payments
    FROM payments p
    LEFT JOIN orders o ON p.order_id = o.order_id
    GROUP BY p.payment_type
)
SELECT
    payment_type,
    total_transactions,
    ROUND(total_payment_value, 2) AS total_payment_value,
    ROUND(delivered_payments, 2) AS delivered_payments,
    ROUND(100.0 * delivered_payments / NULLIF(SUM(delivered_payments) OVER (), 0), 1)
        AS delivered_payment_share_pct
FROM by_method
ORDER BY total_transactions DESC, payment_type;

-- 10 | Group payments for all statuses by the month of purchase.
SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value
FROM orders o
INNER JOIN payments p
    ON o.order_id = p.order_id
GROUP BY order_month
ORDER BY order_month;

-- 11 | Rank the five purchase months with the largest total payments across all statuses.
SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value
FROM orders o
INNER JOIN payments p
    ON o.order_id = p.order_id
GROUP BY order_month
ORDER BY total_payment_value DESC
LIMIT 5;

-- 12 | Calculate mean payment per delivered order with at least one payment record.
SELECT
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value,
    ROUND(SUM(p.payment_value) /
        NULLIF(COUNT(DISTINCT o.order_id), 0), 2) AS avg_payment_per_order
FROM orders o
INNER JOIN payments p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered';

-- 13 | Count unique buyers, cities within states and states in the customer table.
SELECT
    COUNT(*) AS total_customer_records,
    COUNT(DISTINCT customer_unique_id)
        AS unique_customers,
    COUNT(DISTINCT CONCAT(customer_state, '/', customer_city))
        AS total_cities,
    COUNT(DISTINCT customer_state)
        AS total_states
FROM customers;

-- 14 | Classify customers by distinct order count across all statuses.
SELECT
    CASE
        WHEN total_orders = 1
            THEN 'One-Time Customer'
        ELSE 'Repeat Customer'
    END AS customer_type,
    COUNT(*) AS total_customers
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
) AS customer_orders
GROUP BY customer_type;

-- 15 | Calculate the repeat customer rate across all statuses.
SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(
        100.0 * SUM(CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END) / NULLIF(COUNT(*), 0), 2
    ) AS repeat_customer_rate
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    WHERE c.customer_unique_id IS NOT NULL
    GROUP BY c.customer_unique_id
) AS customer_orders;

-- 16 | Rank states by delivered item sales. Aggregate items and payments separately before joining.
WITH item_totals AS (
    SELECT order_id, SUM(price) AS item_sales
    FROM order_items
    GROUP BY order_id
), paid_totals AS (
    SELECT order_id, SUM(payment_value) AS paid
    FROM payments
    GROUP BY order_id
)
SELECT
    c.customer_state,
    COUNT(*) AS all_orders,
    COUNT(DISTINCT CASE WHEN o.order_status = 'delivered' THEN c.customer_unique_id END)
        AS delivered_customers,
    SUM(CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'delivered' THEN i.item_sales END), 2)
        AS delivered_sales,
    ROUND(SUM(CASE WHEN o.order_status = 'delivered' THEN i.item_sales END)
        / NULLIF(SUM(CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END), 0), 2)
        AS avg_order_value,
    ROUND(SUM(CASE WHEN o.order_status = 'delivered' THEN p.paid END), 2)
        AS delivered_payments
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN item_totals i ON i.order_id = o.order_id
LEFT JOIN paid_totals p ON p.order_id = o.order_id
GROUP BY c.customer_state
HAVING SUM(CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END) > 0
ORDER BY delivered_sales DESC, c.customer_state
LIMIT 10;

-- 17 | Rank cities within their state identifiers by delivered item sales nationwide.
WITH item_totals AS (
    SELECT order_id, SUM(price) AS item_sales
    FROM order_items
    GROUP BY order_id
), paid_totals AS (
    SELECT order_id, SUM(payment_value) AS paid
    FROM payments
    GROUP BY order_id
)
SELECT
    c.customer_city, c.customer_state,
    COUNT(*) AS all_orders,
    COUNT(DISTINCT CASE WHEN o.order_status = 'delivered' THEN c.customer_unique_id END)
        AS delivered_customers,
    SUM(CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END) AS delivered_orders,
    ROUND(SUM(CASE WHEN o.order_status = 'delivered' THEN i.item_sales END), 2)
        AS delivered_sales,
    ROUND(SUM(CASE WHEN o.order_status = 'delivered' THEN i.item_sales END)
        / NULLIF(SUM(CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END), 0), 2)
        AS avg_order_value,
    ROUND(SUM(CASE WHEN o.order_status = 'delivered' THEN p.paid END), 2)
        AS delivered_payments
FROM orders o
INNER JOIN customers c ON o.customer_id = c.customer_id
LEFT JOIN item_totals i ON i.order_id = o.order_id
LEFT JOIN paid_totals p ON p.order_id = o.order_id
GROUP BY c.customer_city, c.customer_state
HAVING SUM(CASE WHEN o.order_status = 'delivered' THEN 1 ELSE 0 END) > 0
ORDER BY delivered_sales DESC, c.customer_city, c.customer_state
LIMIT 10;

-- 18 | Compare delivery duration and late rates by state for dated deliveries.
SELECT
    c.customer_state,
    COUNT(*) AS delivered_orders,
    ROUND(AVG(TIMESTAMPDIFF(
        DAY,
        o.order_purchase_timestamp,
        o.order_delivered_customer_date
    )), 2) AS avg_delivery_days,
    ROUND(100.0 * SUM(CASE
        WHEN DATE(o.order_delivered_customer_date)
        > DATE(o.order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) / COUNT(*), 2) AS late_delivery_rate
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
AND o.order_delivered_customer_date IS NOT NULL
AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY late_delivery_rate DESC;

-- 19 | Measure late arrivals among delivered orders with both arrival and promised dates.
SELECT
    COUNT(*) AS total_delivered_orders,
    SUM(CASE
        WHEN DATE(order_delivered_customer_date)
        > DATE(order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) AS late_orders,
    ROUND(100.0 * SUM(CASE
        WHEN DATE(order_delivered_customer_date)
        > DATE(order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) / COUNT(*), 2) AS late_delivery_rate
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL
AND order_estimated_delivery_date IS NOT NULL;

-- 20 | Check how many dated and late orders remain after matching the customer table.
SELECT
    COUNT(*) AS total_delivered_orders,
    SUM(CASE
        WHEN DATE(o.order_delivered_customer_date)
        > DATE(o.order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) AS late_orders
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
AND o.order_delivered_customer_date IS NOT NULL
AND o.order_estimated_delivery_date IS NOT NULL;

-- 21 | Compare late counts and rates by customer state.
SELECT
    c.customer_state,
    COUNT(*) AS delivered_orders,
    SUM(CASE
        WHEN DATE(o.order_delivered_customer_date)
        > DATE(o.order_estimated_delivery_date)
        THEN 1 ELSE 0
    END) AS late_orders,
    ROUND(100.0 * AVG(CASE
        WHEN DATE(o.order_delivered_customer_date)
        > DATE(o.order_estimated_delivery_date)
        THEN 1 ELSE 0
    END), 2) AS late_delivery_rate
FROM orders o
INNER JOIN customers c
    ON o.customer_id = c.customer_id
WHERE o.order_status = 'delivered'
AND o.order_delivered_customer_date IS NOT NULL
AND o.order_estimated_delivery_date IS NOT NULL
GROUP BY c.customer_state
ORDER BY late_delivery_rate DESC, c.customer_state;

-- 22 | Find the leading product categories by delivered item sales, retaining unknown categories.
SELECT
    COALESCE(
        ct.product_category_name_english,
        p.product_category_name,
        'Unknown'
    ) AS category,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS units_sold,
    ROUND(SUM(oi.price), 2) AS total_sales
FROM order_items oi
LEFT JOIN products p
    ON oi.product_id = p.product_id
INNER JOIN orders o
    ON oi.order_id = o.order_id
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY total_sales DESC
LIMIT 10;

-- 23 | Identify sellers with the largest delivered item sales and their freight totals.
SELECT
    oi.seller_id,
    COUNT(DISTINCT oi.order_id) AS total_orders,
    COUNT(*) AS units_sold,
    ROUND(SUM(oi.price), 2) AS total_sales,
    ROUND(SUM(oi.freight_value), 2)
        AS total_freight
FROM order_items oi
INNER JOIN orders o
    ON oi.order_id = o.order_id
WHERE o.order_status = 'delivered'
GROUP BY oi.seller_id
ORDER BY total_sales DESC
LIMIT 10;

-- 24 | Rank sellers and calculate their shares before limiting the output to ten rows.
WITH seller_sales AS (
    SELECT
        oi.seller_id,
        SUM(oi.price) AS total_sales
    FROM order_items oi
    INNER JOIN orders o
        ON oi.order_id = o.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY oi.seller_id
)
SELECT
    seller_id,
    ROUND(total_sales, 2) AS total_sales,
    ROUND(
        100.0 * total_sales /
        NULLIF(SUM(total_sales) OVER (), 0), 2
    ) AS sales_contribution_pct,
    RANK() OVER (
        ORDER BY total_sales DESC
    ) AS seller_rank
FROM seller_sales
ORDER BY seller_rank, seller_id
LIMIT 10;

-- 25 | Calculate month-over-month growth only for adjacent calendar months with a nonzero base.
WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
        YEAR(o.order_purchase_timestamp) * 12 + MONTH(o.order_purchase_timestamp) AS month_num,
        SUM(oi.price) AS total_sales
    FROM orders o
    INNER JOIN order_items oi ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
      AND o.order_purchase_timestamp IS NOT NULL
    GROUP BY order_month, month_num
), growth AS (
    SELECT
        order_month, total_sales, month_num,
        LAG(month_num) OVER (ORDER BY month_num) AS prior_month_num,
        LAG(total_sales) OVER (ORDER BY month_num) AS prior_sales
    FROM monthly_sales
)
SELECT
    order_month,
    ROUND(total_sales, 2) AS total_sales,
    CASE WHEN month_num = prior_month_num + 1
         THEN ROUND(prior_sales, 2) END AS previous_month_sales,
    CASE WHEN month_num = prior_month_num + 1
         THEN ROUND(100.0 * (total_sales - prior_sales) / NULLIF(prior_sales, 0), 2)
    END AS growth_percentage
FROM growth
ORDER BY order_month;


-- Optional import reference for an empty schema
-- The orders table must already exist and contain the Olist order records.
-- The blocks below are disabled so rerunning this file cannot reload data.
-- For a new installation, copy only the needed block to a separate SQL tab.
-- Check the target table is empty and adapt the CSV path to the MySQL server.

/*
CREATE TABLE IF NOT EXISTS payments (
    order_id VARCHAR(50),
    payment_sequential INT,
    payment_type VARCHAR(30),
    payment_installments INT,
    payment_value DECIMAL(10,2),
    PRIMARY KEY (order_id, payment_sequential)
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.4/Uploads/olist_order_payments_dataset.csv'
INTO TABLE payments
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, payment_sequential, payment_type,
payment_installments, @payment_value)
SET payment_value =
TRIM(TRAILING '\r' FROM @payment_value);
*/

/*
CREATE TABLE IF NOT EXISTS customers (
    customer_id VARCHAR(50) PRIMARY KEY,
    customer_unique_id VARCHAR(50),
    customer_zip_code_prefix VARCHAR(10),
    customer_city VARCHAR(100),
    customer_state VARCHAR(5)
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.4/Uploads/olist_customers_dataset.csv'
INTO TABLE customers
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(customer_id, customer_unique_id,
customer_zip_code_prefix, customer_city,
@customer_state)
SET customer_state =
TRIM(TRAILING '\r' FROM @customer_state);
*/

/*
CREATE TABLE IF NOT EXISTS order_items (
    order_id VARCHAR(50),
    order_item_id INT,
    product_id VARCHAR(50),
    seller_id VARCHAR(50),
    shipping_limit_date DATETIME,
    price DECIMAL(10,2),
    freight_value DECIMAL(10,2),
    PRIMARY KEY (order_id, order_item_id)
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.4/Uploads/olist_order_items_dataset.csv'
INTO TABLE order_items
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(order_id, order_item_id, product_id,
seller_id, shipping_limit_date,
price, @freight_value)
SET freight_value =
TRIM(TRAILING '\r' FROM @freight_value);
*/

/*
CREATE TABLE IF NOT EXISTS products (
    product_id VARCHAR(50) PRIMARY KEY,
    product_category_name VARCHAR(100),
    product_name_lenght INT,
    product_description_lenght INT,
    product_photos_qty INT,
    product_weight_g INT,
    product_length_cm INT,
    product_height_cm INT,
    product_width_cm INT
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.4/Uploads/olist_products_dataset.csv'
INTO TABLE products
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_id, @category, @name_length,
@description_length, @photos, @weight,
@length, @height, @width)
SET
product_category_name = NULLIF(@category, ''),
product_name_lenght = NULLIF(@name_length, ''),
product_description_lenght = NULLIF(@description_length, ''),
product_photos_qty = NULLIF(@photos, ''),
product_weight_g = NULLIF(@weight, ''),
product_length_cm = NULLIF(@length, ''),
product_height_cm = NULLIF(@height, ''),
product_width_cm = NULLIF(TRIM(TRAILING '\r' FROM @width), '');
*/

/*
CREATE TABLE IF NOT EXISTS category_translation (
    product_category_name VARCHAR(100) PRIMARY KEY,
    product_category_name_english VARCHAR(100)
);

LOAD DATA INFILE
'C:/ProgramData/MySQL/MySQL Server 8.4/Uploads/product_category_name_translation.csv'
INTO TABLE category_translation
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','
OPTIONALLY ENCLOSED BY '"'
LINES TERMINATED BY '\n'
IGNORE 1 ROWS
(product_category_name, @english_name)
SET product_category_name_english =
TRIM(TRAILING '\r' FROM @english_name);
*/
