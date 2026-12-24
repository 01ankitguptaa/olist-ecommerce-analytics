SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_status
ORDER BY total_orders DESC;    


SELECT
    DATE_FORMAT(order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(*) AS total_orders
FROM orders
GROUP BY order_month
ORDER BY order_month;    


SELECT
    ROUND(AVG(TIMESTAMPDIFF(
        DAY,
        order_purchase_timestamp,
        order_delivered_customer_date
    )), 2) AS avg_delivery_days
FROM orders
WHERE order_delivered_customer_date IS NOT NULL;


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

SELECT
    order_status,
    COUNT(*) AS total_orders
FROM orders
WHERE order_delivered_customer_date IS NULL
GROUP BY order_status;


SELECT
    ROUND(
        100.0 * SUM(
            CASE
                WHEN DATE(order_delivered_customer_date)
                <= DATE(order_estimated_delivery_date)
                THEN 1 ELSE 0
            END
        ) / COUNT(*), 2
    ) AS on_time_delivery_rate
FROM orders
WHERE order_status = 'delivered'
AND order_delivered_customer_date IS NOT NULL
AND order_estimated_delivery_date IS NOT NULL;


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


USE ecommerce;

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


SELECT
    COUNT(*) AS total_payment_records,
    COUNT(DISTINCT order_id) AS unique_orders,
    ROUND(SUM(payment_value), 2) AS total_payment_value,
    ROUND(
        SUM(payment_value) /
        COUNT(DISTINCT order_id), 2
    ) AS average_order_value
FROM payments;


SELECT
    payment_type,
    COUNT(*) AS total_transactions,
    ROUND(SUM(payment_value), 2) AS total_payment_value
FROM payments
GROUP BY payment_type
ORDER BY total_transactions DESC;


SELECT
    DATE_FORMAT(o.order_purchase_timestamp, '%Y-%m') AS order_month,
    COUNT(DISTINCT o.order_id) AS total_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value
FROM orders o
INNER JOIN payments p
    ON o.order_id = p.order_id
GROUP BY order_month
ORDER BY order_month;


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

SELECT
    COUNT(DISTINCT o.order_id) AS delivered_orders,
    ROUND(SUM(p.payment_value), 2) AS total_payment_value,
    ROUND(SUM(p.payment_value) /
        COUNT(DISTINCT o.order_id), 2) AS average_order_value
FROM orders o
INNER JOIN payments p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered';


USE ecommerce;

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


SELECT
    COUNT(*) AS total_customer_records,
    COUNT(DISTINCT customer_unique_id)
        AS unique_customers,
    COUNT(DISTINCT customer_city)
        AS total_cities,
    COUNT(DISTINCT customer_state)
        AS total_states
FROM customers;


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
    GROUP BY c.customer_unique_id
) AS customer_orders
GROUP BY customer_type;


SELECT
    COUNT(*) AS total_customers,
    SUM(CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END) AS repeat_customers,
    ROUND(
        100.0 * SUM(CASE WHEN total_orders > 1
        THEN 1 ELSE 0 END) / COUNT(*), 2
    ) AS repeat_customer_rate
FROM (
    SELECT
        c.customer_unique_id,
        COUNT(DISTINCT o.order_id) AS total_orders
    FROM customers c
    INNER JOIN orders o
        ON c.customer_id = o.customer_id
    GROUP BY c.customer_unique_id
) AS customer_orders;


SELECT
    c.customer_state,
    COUNT(DISTINCT c.customer_unique_id)
        AS total_customers,
    COUNT(DISTINCT o.order_id)
        AS total_orders,
    ROUND(SUM(p.payment_value), 2)
        AS total_sales
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
INNER JOIN payments p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_state
ORDER BY total_sales DESC
LIMIT 10;


SELECT
    c.customer_city,
    c.customer_state,
    COUNT(DISTINCT o.order_id)
        AS total_orders,
    ROUND(SUM(p.payment_value), 2)
        AS total_sales
FROM customers c
INNER JOIN orders o
    ON c.customer_id = o.customer_id
INNER JOIN payments p
    ON o.order_id = p.order_id
WHERE o.order_status = 'delivered'
GROUP BY c.customer_city, c.customer_state
ORDER BY total_sales DESC
LIMIT 10;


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
ORDER BY late_delivery_rate + 0 DESC;


USE ecommerce;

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



USE ecommerce;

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


USE ecommerce;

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
INNER JOIN products p
    ON oi.product_id = p.product_id
INNER JOIN orders o
    ON oi.order_id = o.order_id
LEFT JOIN category_translation ct
    ON p.product_category_name = ct.product_category_name
WHERE o.order_status = 'delivered'
GROUP BY category
ORDER BY total_sales DESC
LIMIT 10;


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
        SUM(total_sales) OVER (), 2
    ) AS sales_contribution_pct,
    RANK() OVER (
        ORDER BY total_sales DESC
    ) AS seller_rank
FROM seller_sales
ORDER BY seller_rank
LIMIT 10;


WITH monthly_sales AS (
    SELECT
        DATE_FORMAT(o.order_purchase_timestamp,
        '%Y-%m') AS order_month,
        SUM(oi.price) AS total_sales
    FROM orders o
    INNER JOIN order_items oi
        ON o.order_id = oi.order_id
    WHERE o.order_status = 'delivered'
    GROUP BY order_month
),
growth AS (
    SELECT
        order_month,
        total_sales,
        LAG(total_sales) OVER (
            ORDER BY order_month
        ) AS previous_month_sales
    FROM monthly_sales
)
SELECT
    order_month,
    ROUND(total_sales, 2) AS total_sales,
    ROUND(previous_month_sales, 2)
        AS previous_month_sales,
    ROUND(
        100.0 * (total_sales - previous_month_sales)
        / NULLIF(previous_month_sales, 0), 2
    ) AS growth_percentage
FROM growth
ORDER BY order_month;