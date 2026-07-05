
/* ================================================================================
   PROJECT TITLE   : SQL Advanced Analytics - Superstore Sales Dataset
   SUBMITTED BY     : Yashashree
   INTERNSHIP       : Celebal Technologies - Data Engineering Internship
   TOOL USED        : MySQL Workbench
   OBJECTIVE:
   Apply Subqueries, CTEs, and Window Functions to analyze sales data
   from the Superstore dataset and answer key business questions.
   ================================================================================ */
 
 
 
/* ================================================================================
   STEP 1 : SETUP DATA
   --------------------------------------------------------------------------------
   - Import the Superstore dataset into a staging table (superstore_raw)
   - Create 3 clean tables from it: customers, products, orders
   - Populate them using SELECT DISTINCT
   ================================================================================ */
 
-- 1.1 Create and select the database
CREATE DATABASE IF NOT EXISTS superstoredb;
USE superstoredb;
 
-- 1.2 Import Superstore dataset into 'superstore_raw'
-- (Done via MySQL Workbench > Table Data Import Wizard)
-- Verify the import:
SELECT * FROM superstore_raw LIMIT 10;
SELECT COUNT(*) FROM superstore_raw;
 
 
-- 1.3 CUSTOMERS TABLE — created using SELECT DISTINCT
CREATE TABLE customers AS
SELECT DISTINCT
    `Customer ID`,
    `Customer Name`,
    Segment,
    Country,
    City,
    State,
    `Postal Code`,
    Region
FROM superstore_raw;
 
 
-- 1.4 PRODUCTS TABLE — created using SELECT DISTINCT
CREATE TABLE products AS
SELECT DISTINCT
    `Product ID`,
    Category,
    `Sub-Category`,
    `Product Name`
FROM superstore_raw;
 
 
-- 1.5 ORDERS TABLE — created using SELECT DISTINCT
CREATE TABLE orders AS
SELECT DISTINCT
    `Row ID`,
    `Order ID`,
    `Order Date`,
    `Ship Date`,
    `Ship Mode`,
    `Customer ID`,
    `Product ID`,
    Sales,
    Quantity,
    Discount,
    Profit
FROM superstore_raw;
 
 
-- 1.6 Clean up column names (standardize to lowercase / underscore format)
 
-- CUSTOMERS table
ALTER TABLE customers RENAME COLUMN `Customer ID`   TO customer_id;
ALTER TABLE customers RENAME COLUMN `Customer Name` TO customer_name;
ALTER TABLE customers RENAME COLUMN `Postal Code`   TO postal_code;
 
-- ORDERS table
ALTER TABLE orders RENAME COLUMN `Row ID`      TO row_id;
ALTER TABLE orders RENAME COLUMN `Order ID`    TO order_id;
ALTER TABLE orders RENAME COLUMN `Order Date`  TO order_date;
ALTER TABLE orders RENAME COLUMN `Ship Date`   TO ship_date;
ALTER TABLE orders RENAME COLUMN `Ship Mode`   TO ship_mode;
ALTER TABLE orders RENAME COLUMN `Customer ID` TO customer_id;
ALTER TABLE orders RENAME COLUMN `Product ID`  TO product_id;
ALTER TABLE orders RENAME COLUMN Sales         TO sales;
ALTER TABLE orders RENAME COLUMN Quantity      TO quantity;
ALTER TABLE orders RENAME COLUMN Discount      TO discount;
ALTER TABLE orders RENAME COLUMN Profit        TO profit;
 
-- PRODUCTS table
ALTER TABLE products RENAME COLUMN `Product ID`   TO product_id;
ALTER TABLE products RENAME COLUMN `Sub-Category`  TO sub_category;
ALTER TABLE products RENAME COLUMN `Product Name`  TO product_name;
ALTER TABLE products RENAME COLUMN Category        TO category;
 
 
-- 1.7 Verify final structure and row counts
DESCRIBE customers;
DESCRIBE orders;
DESCRIBE products;
 
SELECT COUNT(*) AS total_customers FROM customers;
SELECT COUNT(*) AS total_orders    FROM orders;
SELECT COUNT(*) AS total_products  FROM products;
 
-- 1.8 Preview actual data in each table (for screenshots / sanity check)
SELECT * FROM customers LIMIT 10;
SELECT * FROM orders LIMIT 10;
SELECT * FROM products LIMIT 10;
 
 
 
/* ================================================================================
   STEP 2 : REQUIRED QUERIES
   --------------------------------------------------------------------------------
   Write and execute SQL queries covering Subqueries, CTEs, and Window Functions
   ================================================================================ */
 
-- --------------------------------------------------------------------------------
-- QUERY 1 — Orders with sales greater than the average sales      [Subquery]
-- --------------------------------------------------------------------------------
SELECT *
FROM orders
WHERE sales > (SELECT AVG(sales) FROM orders);
 
 
-- --------------------------------------------------------------------------------
-- QUERY 2 — Highest sales order for each customer      [Correlated Subquery]
-- --------------------------------------------------------------------------------
SELECT
    o.customer_id,
    o.order_id,
    o.sales
FROM orders o
WHERE o.sales = (
    SELECT MAX(o2.sales)
    FROM orders o2
    WHERE o2.customer_id = o.customer_id
);
 
 
-- --------------------------------------------------------------------------------
-- QUERY 3 — Total sales for each customer      [CTE]
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT *
FROM customer_sales
ORDER BY total_sales DESC;
 
 
-- --------------------------------------------------------------------------------
-- QUERY 4 — Customers whose total sales are above average      [CTE + Subquery]
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT *
FROM customer_sales
WHERE total_sales > (SELECT AVG(total_sales) FROM customer_sales)
ORDER BY total_sales DESC;
 
 
-- --------------------------------------------------------------------------------
-- QUERY 5 — Rank all customers based on total sales      [Window Function: RANK]
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT
    customer_id,
    customer_name,
    total_sales,
    RANK() OVER (ORDER BY total_sales DESC) AS customer_rank
FROM customer_sales
ORDER BY customer_rank;
 
 
-- --------------------------------------------------------------------------------
-- QUERY 6 — Row number for each order within a customer
--           [Window Function: ROW_NUMBER + PARTITION BY]
-- --------------------------------------------------------------------------------
SELECT
    customer_id,
    order_id,
    order_date,
    sales,
    ROW_NUMBER() OVER (PARTITION BY customer_id ORDER BY order_date) AS order_seq
FROM orders;
 
 
-- --------------------------------------------------------------------------------
-- QUERY 7 — Top 3 customers based on total sales      [Window Function]
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
),
ranked_customers AS (
    SELECT
        customer_id,
        customer_name,
        total_sales,
        RANK() OVER (ORDER BY total_sales DESC) AS sales_rank
    FROM customer_sales
)
SELECT *
FROM ranked_customers
WHERE sales_rank <= 3;
 
 
 
/* ================================================================================
   STEP 3 : FINAL COMBINED QUERY
   --------------------------------------------------------------------------------
   Combine JOIN + CTE + Window Function together
   Output columns: Customer Name, Total Sales, Rank
   ================================================================================ */
 
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT
    customer_name,
    total_sales,
    RANK() OVER (ORDER BY total_sales DESC) AS customer_rank
FROM customer_sales
ORDER BY customer_rank;
 
 
 
/* ================================================================================
   MINI PROJECT : CUSTOMER SALES INSIGHTS
   ================================================================================ */
 
-- --------------------------------------------------------------------------------
-- Q1 — Who are the TOP 5 customers?
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT customer_name, total_sales
FROM customer_sales
ORDER BY total_sales DESC
LIMIT 5;
 
 
-- --------------------------------------------------------------------------------
-- Q2 — Who are the BOTTOM 5 customers?
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT customer_name, total_sales
FROM customer_sales
ORDER BY total_sales ASC
LIMIT 5;
 
 
-- --------------------------------------------------------------------------------
-- Q3 — Which customers made only ONE order?
-- --------------------------------------------------------------------------------
WITH order_counts AS (
    SELECT
        customer_id,
        COUNT(DISTINCT order_id) AS order_count
    FROM orders
    GROUP BY customer_id
)
SELECT
    c.customer_id,
    c.customer_name,
    oc.order_count
FROM order_counts oc
JOIN customers c ON c.customer_id = oc.customer_id
WHERE oc.order_count = 1;
 
 
-- --------------------------------------------------------------------------------
-- Q4 — Which customers have ABOVE-AVERAGE sales?
-- --------------------------------------------------------------------------------
WITH customer_sales AS (
    SELECT
        c.customer_id,
        c.customer_name,
        SUM(o.sales) AS total_sales
    FROM customers c
    JOIN orders o ON c.customer_id = o.customer_id
    GROUP BY c.customer_id, c.customer_name
)
SELECT
    customer_id,
    customer_name,
    total_sales
FROM customer_sales
WHERE total_sales > (SELECT AVG(total_sales) FROM customer_sales)
ORDER BY total_sales DESC;
 
 
-- --------------------------------------------------------------------------------
-- Q5 — What is the HIGHEST ORDER VALUE per customer?
-- --------------------------------------------------------------------------------
SELECT
    o.customer_id,
    o.order_id,
    o.sales AS highest_order_value
FROM orders o
WHERE o.sales = (
    SELECT MAX(o2.sales)
    FROM orders o2
    WHERE o2.customer_id = o.customer_id
);
 
 
 
/* ================================================================================
   KEY INSIGHTS
   --------------------------------------------------------------------------------
   1. A small group of top customers contributes a large share of total revenue
      (classic 80/20 pattern — few customers, most of the business).
 
   2. Bottom customers generate very low sales — a good target segment for
      re-engagement or marketing campaigns.
 
   3. Single-order customers represent a high churn-risk segment and could
      benefit from follow-up offers or loyalty incentives.
 
   4. Above-average customers are strong candidates for a loyalty/rewards
      program, since they already contribute more than the typical customer.
   ================================================================================ */
 
 
/* ================================================================================
                                END OF PROJECT
                     Submitted by: Yashashree | Celebal Technologies
   ================================================================================ */