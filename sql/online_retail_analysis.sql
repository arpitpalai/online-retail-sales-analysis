CREATE DATABASE online_retail;


DROP TABLE IF EXISTS sales;
CREATE TABLE sales (
    invoice_no VARCHAR(20),
    stock_code VARCHAR(30),
    description TEXT,
    quantity INTEGER,
    invoice_date TIMESTAMP,
    unit_price NUMERIC(12,4),
    customer_id VARCHAR(30),
    country VARCHAR(100),
    revenue NUMERIC(14,2),
    invoice_year INTEGER,
    invoice_month INTEGER,
    invoice_month_name VARCHAR(20),
    is_cancellation BOOLEAN	
);


SELECT * FROM sales;

-- DATA QUALITY CHECKS

-- 1. Row count
SELECT COUNT(*) AS row_count
FROM sales;

-- 2. Missing customer IDs
SELECT COUNT(*) AS missing_customer_id
FROM sales
WHERE customer_id IS NULL;


-- 3. Invalid quantity
SELECT COUNT(*) AS invalid_quantity
FROM sales
WHERE quantity <= 0;

-- 4. Invalid price
SELECT COUNT(*) AS invalid_price
FROM sales
WHERE unit_price <= 0;

-- 5. Duplicate transaction lines
SELECT
    invoice_no,
    stock_code,
    invoice_date,
    quantity,
    unit_price,
    COUNT(*) AS duplicate_count
FROM sales
GROUP BY invoice_no, stock_code, invoice_date, quantity, unit_price
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- 6. Date range
SELECT
    MIN(invoice_date) AS first_transaction,
    MAX(invoice_date) AS last_transaction
FROM sales;

-- 7. Revenue reconciliation
SELECT
    ROUND(SUM(quantity * unit_price), 2) AS calculated_revenue,
    ROUND(SUM(revenue), 2) AS stored_revenue
FROM sales;


-- BUSINESS ANALYSIS

-- Q1. Total revenue
SELECT ROUND(SUM(revenue), 2) AS total_revenue
FROM sales;


-- Q2. Monthly revenue
SELECT
    invoice_year,
    invoice_month,
    invoice_month_name,
    ROUND(SUM(revenue), 2) AS monthly_revenue
FROM sales
GROUP BY invoice_year, invoice_month, invoice_month_name
ORDER BY invoice_year, invoice_month;


-- Q3. Top 10 products by revenue
SELECT
    stock_code,
    description,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM sales
GROUP BY stock_code, description
ORDER BY total_revenue DESC
LIMIT 10;


-- Q4. Top 10 products by quantity sold
SELECT
    stock_code,
    description,
    SUM(quantity) AS units_sold
FROM sales
GROUP BY stock_code, description
ORDER BY units_sold DESC
LIMIT 10;


-- Q5. Top 10 customers by revenue
SELECT
    customer_id,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM sales
WHERE customer_id IS NOT NULL
GROUP BY customer_id
ORDER BY total_revenue DESC
LIMIT 10;


-- Q6. Revenue by country
SELECT
    country,
    ROUND(SUM(revenue), 2) AS total_revenue
FROM sales
GROUP BY country
ORDER BY total_revenue DESC;


-- Q7. Orders and average order value by country
WITH country_orders AS (
    SELECT
        country,
        COUNT(DISTINCT invoice_no) AS total_orders,
        SUM(revenue) AS total_revenue
    FROM sales
    GROUP BY country
)
SELECT
    country,
    total_orders,
    ROUND(total_revenue, 2) AS total_revenue,
    ROUND(total_revenue / NULLIF(total_orders, 0), 2) AS average_order_value
FROM country_orders
ORDER BY total_revenue DESC;


-- Q8. Products with high volume but relatively low revenue
WITH product_metrics AS (
    SELECT
        stock_code,
        description,
        SUM(quantity) AS units_sold,
        SUM(revenue) AS revenue
    FROM sales
    GROUP BY stock_code, description
)
SELECT
    stock_code,
    description,
    units_sold,
    ROUND(revenue, 2) AS revenue,
    ROUND(revenue / NULLIF(units_sold, 0), 2) AS revenue_per_unit
FROM product_metrics
WHERE units_sold >= 100
ORDER BY revenue_per_unit ASC
LIMIT 20;


-- Q9. Revenue share by country
WITH country_revenue AS (
    SELECT
        country,
        SUM(revenue) AS revenue
    FROM sales
    GROUP BY country
),
total AS (
    SELECT SUM(revenue) AS total_revenue
    FROM country_revenue
)
SELECT
    country,
    ROUND(revenue, 2) AS revenue,
    ROUND(100.0 * revenue / NULLIF(total_revenue, 0), 2) AS revenue_share_pct
FROM country_revenue
CROSS JOIN total
ORDER BY revenue DESC;


-- Q10. Rank countries by revenue
WITH country_revenue AS (
    SELECT
        country,
        SUM(revenue) AS revenue
    FROM sales
    GROUP BY country
)
SELECT
    country,
    ROUND(revenue, 2) AS revenue,
    RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM country_revenue
ORDER BY revenue_rank;

