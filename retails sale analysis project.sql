CREATE DATABASE IF NOT EXISTS retail_sales_analysis;

USE retail_sales_analysis;

CREATE TABLE IF NOT EXISTS retail_sales_raw (
    import_row_id BIGINT UNSIGNED NOT NULL AUTO_INCREMENT,
    transactions_id VARCHAR(50) NULL,
    sale_date VARCHAR(50) NULL,
    sale_time VARCHAR(50) NULL,
    customer_id VARCHAR(50) NULL,
    gender VARCHAR(30) NULL,
    age VARCHAR(20) NULL,
    category VARCHAR(100) NULL,
    quantiy VARCHAR(20) NULL,
    price_per_unit VARCHAR(30) NULL,
    cogs VARCHAR(30) NULL,
    total_sale VARCHAR(30) NULL,
    PRIMARY KEY (import_row_id),
    INDEX idx_raw_transactions_id (transactions_id)
);

SELECT DATABASE();
SHOW TABLES;
DESCRIBE retail_sales_raw;

----- DATA CLEANING ---
USE retail_sales_analysis;

-- Check the number of imported source rows.
SELECT COUNT(*) AS raw_row_count
FROM retail_sales_raw;

-- Find blank values in the fields needed to identify and analyze a sale.
SELECT
    SUM(NULLIF(TRIM(transactions_id), '') IS NULL) AS missing_transaction_id,
    SUM(NULLIF(TRIM(sale_date), '') IS NULL) AS missing_sale_date,
    SUM(NULLIF(TRIM(sale_time), '') IS NULL) AS missing_sale_time,
    SUM(NULLIF(TRIM(customer_id), '') IS NULL) AS missing_customer_id,
    SUM(NULLIF(TRIM(category), '') IS NULL) AS missing_category,
    SUM(NULLIF(TRIM(quantiy), '') IS NULL) AS missing_quantity,
    SUM(NULLIF(TRIM(price_per_unit), '') IS NULL) AS missing_price,
    SUM(NULLIF(TRIM(total_sale), '') IS NULL) AS missing_total_sale,
    SUM(NULLIF(TRIM(age), '') IS NULL) AS missing_age
FROM retail_sales_raw;

-- Check for repeated source transaction IDs before enforcing uniqueness.
SELECT
    transactions_id,
    COUNT(*) AS duplicate_count
FROM retail_sales_raw
GROUP BY transactions_id
HAVING COUNT(*) > 1;

-- Inspect the source spellings before normalizing categories or gender.
SELECT gender, COUNT(*) AS row_count
FROM retail_sales_raw
GROUP BY gender
ORDER BY gender;

SELECT category, COUNT(*) AS row_count
FROM retail_sales_raw
GROUP BY category
ORDER BY category;

-- Confirm whether the source total equals quantity multiplied by unit price.
SELECT COUNT(*) AS sales_calculation_mismatches
FROM retail_sales_raw
WHERE NULLIF(TRIM(quantiy), '') REGEXP '^[0-9]+$'
  AND NULLIF(TRIM(price_per_unit), '') REGEXP '^[0-9]+([.][0-9]{1,2})?$'
  AND NULLIF(TRIM(total_sale), '') REGEXP '^[0-9]+([.][0-9]{1,2})?$'
  AND CAST(TRIM(total_sale) AS DECIMAL(12, 2))
      <> CAST(TRIM(quantiy) AS UNSIGNED)
         * CAST(TRIM(price_per_unit) AS DECIMAL(10, 2));

CREATE TABLE IF NOT EXISTS retail_sales_clean (
    transaction_id INT NOT NULL,
    sale_date DATE NOT NULL,
    sale_time TIME NOT NULL,
    customer_id INT NOT NULL,
    gender VARCHAR(10) NOT NULL,
    age TINYINT UNSIGNED NULL,
    product_category VARCHAR(100) NOT NULL,
    quantity SMALLINT UNSIGNED NOT NULL,
    price_per_unit DECIMAL(10, 2) NOT NULL,
    total_sale DECIMAL(12, 2) NOT NULL,
    PRIMARY KEY (transaction_id),
    INDEX idx_clean_sale_date (sale_date),
    INDEX idx_clean_customer_id (customer_id),
    INDEX idx_clean_product_category (product_category),
    CHECK (quantity > 0),
    CHECK (price_per_unit >= 0),
    CHECK (total_sale >= 0)
);

-- Rebuild this derived table from the unchanged raw import when this script is rerun.
DELETE FROM retail_sales_clean;

INSERT INTO retail_sales_clean (
    transaction_id,
    sale_date,
    sale_time,
    customer_id,
    gender,
    age,
    product_category,
    quantity,
    price_per_unit,
    total_sale
)
WITH eligible_rows AS (
    SELECT
        r.*,
        ROW_NUMBER() OVER (
            PARTITION BY TRIM(r.transactions_id)
            ORDER BY r.import_row_id
        ) AS duplicate_number
    FROM retail_sales_raw AS r
    WHERE NULLIF(TRIM(r.transactions_id), '') REGEXP '^[0-9]+$'
      AND TRIM(r.sale_date) REGEXP '^[0-9]{4}-[0-9]{2}-[0-9]{2}$'
      AND STR_TO_DATE(TRIM(r.sale_date), '%Y-%m-%d') IS NOT NULL
      AND TRIM(r.sale_time) REGEXP '^[0-9]{2}:[0-9]{2}:[0-9]{2}$'
      AND STR_TO_DATE(TRIM(r.sale_time), '%H:%i:%s') IS NOT NULL
      AND NULLIF(TRIM(r.customer_id), '') REGEXP '^[0-9]+$'
      AND NULLIF(TRIM(r.category), '') IS NOT NULL
      AND NULLIF(TRIM(r.quantiy), '') REGEXP '^[0-9]+$'
      AND NULLIF(TRIM(r.price_per_unit), '') REGEXP '^[0-9]+([.][0-9]{1,2})?$'
      AND NULLIF(TRIM(r.total_sale), '') REGEXP '^[0-9]+([.][0-9]{1,2})?$'
),
typed_rows AS (
    SELECT
        CAST(TRIM(transactions_id) AS UNSIGNED) AS transaction_id,
        CAST(STR_TO_DATE(TRIM(sale_date), '%Y-%m-%d') AS DATE) AS sale_date,
        CAST(STR_TO_DATE(TRIM(sale_time), '%H:%i:%s') AS TIME) AS sale_time,
        CAST(TRIM(customer_id) AS UNSIGNED) AS customer_id,
        CASE LOWER(TRIM(gender))
            WHEN 'male' THEN 'Male'
            WHEN 'female' THEN 'Female'
            ELSE 'Unknown'
        END AS gender,
        CASE
            WHEN NULLIF(TRIM(age), '') REGEXP '^[0-9]+$'
                THEN CAST(TRIM(age) AS UNSIGNED)
            ELSE NULL
        END AS age,
        CASE LOWER(TRIM(category))
            WHEN 'beauty' THEN 'Beauty'
            WHEN 'clothing' THEN 'Clothing'
            WHEN 'electronics' THEN 'Electronics'
            ELSE TRIM(category)
        END AS product_category,
        CAST(TRIM(quantiy) AS UNSIGNED) AS quantity,
        CAST(TRIM(price_per_unit) AS DECIMAL(10, 2)) AS price_per_unit,
        CAST(TRIM(total_sale) AS DECIMAL(12, 2)) AS total_sale
    FROM eligible_rows
    WHERE duplicate_number = 1
)
SELECT
    transaction_id,
    sale_date,
    sale_time,
    customer_id,
    gender,
    age,
    product_category,
    quantity,
    price_per_unit,
    total_sale
FROM typed_rows
WHERE quantity > 0
  AND total_sale = quantity * price_per_unit;

-- Report the effect of cleaning and verify the retained sales calculations.
SELECT
    (SELECT COUNT(*) FROM retail_sales_raw) AS raw_rows,
    (SELECT COUNT(*) FROM retail_sales_clean) AS clean_rows,
    (SELECT COUNT(*) FROM retail_sales_raw)
        - (SELECT COUNT(*) FROM retail_sales_clean) AS excluded_rows;

SELECT
    COUNT(*) AS clean_sales_calculation_mismatches
FROM retail_sales_clean
WHERE total_sale <> quantity * price_per_unit;

SELECT
    COUNT(*) AS clean_rows_with_unknown_gender
FROM retail_sales_clean
WHERE gender = 'Unknown';

--- BASIC ANALYSIS ---- 
USE retail_sales_analysis;

-- SELECT: return chosen columns rather than every field.
SELECT transaction_id, sale_date, product_category, total_sale
FROM retail_sales_clean;

-- WHERE: filter to one category. ORDER BY sorts the highest sale first.
SELECT transaction_id, product_category, total_sale
FROM retail_sales_clean
WHERE product_category = 'Electronics'
ORDER BY total_sale DESC;

-- DISTINCT: list each category once.
SELECT DISTINCT product_category
FROM retail_sales_clean
ORDER BY product_category;

-- COUNT counts rows; COUNT(DISTINCT ...) counts different customers.
SELECT
    COUNT(*) AS transaction_count,
    COUNT(DISTINCT customer_id) AS unique_customer_count
FROM retail_sales_clean;

-- SUM, AVG, MIN, and MAX summarize revenue values.
SELECT
    SUM(total_sale) AS total_revenue,
    AVG(total_sale) AS average_transaction_value,
    MIN(total_sale) AS smallest_transaction,
    MAX(total_sale) AS largest_transaction
FROM retail_sales_clean;


--- INTERMEDIATE ANALYSYS --
USE retail_sales_analysis;

-- GROUP BY calculates category-level totals; HAVING filters grouped results.
SELECT
    product_category,
    COUNT(*) AS transaction_count,
    SUM(total_sale) AS revenue
FROM retail_sales_clean
GROUP BY product_category
HAVING SUM(total_sale) > 0
ORDER BY revenue DESC;

-- CASE creates a readable age segment for customer-demographic reporting.
SELECT
    CASE
        WHEN age < 25 THEN 'Under 25'
        WHEN age BETWEEN 25 AND 44 THEN '25-44'
        WHEN age >= 45 THEN '45+'
        ELSE 'Unknown'
    END AS age_group,
    COUNT(*) AS transaction_count,
    SUM(total_sale) AS revenue
FROM retail_sales_clean
GROUP BY age_group
ORDER BY revenue DESC;

-- Date functions summarize sales by calendar month.
SELECT
    DATE_FORMAT(sale_date, '%Y-%m') AS sales_month,
    COUNT(*) AS transaction_count,
    SUM(total_sale) AS monthly_revenue
FROM retail_sales_clean
GROUP BY DATE_FORMAT(sale_date, '%Y-%m')
ORDER BY sales_month;

-- String functions trim and standardize text for display.
SELECT
    UPPER(TRIM(product_category)) AS category_label,
    COUNT(*) AS transaction_count
FROM retail_sales_clean
GROUP BY UPPER(TRIM(product_category))
ORDER BY category_label;

-- A subquery finds customers whose revenue is above the average customer revenue.
SELECT
    customer_id,
    customer_revenue
FROM (
    SELECT customer_id, SUM(total_sale) AS customer_revenue
    FROM retail_sales_clean
    GROUP BY customer_id
) AS customer_totals
WHERE customer_revenue > (
    SELECT AVG(customer_revenue)
    FROM (
        SELECT SUM(total_sale) AS customer_revenue
        FROM retail_sales_clean
        GROUP BY customer_id
    ) AS average_customer_totals
)
ORDER BY customer_revenue DESC;

-- Join customer spending to a customer profile summarized from the same sales.
WITH customer_spending AS (
    SELECT customer_id, SUM(total_sale) AS total_revenue
    FROM retail_sales_clean
    GROUP BY customer_id
),
customer_profiles AS (
    SELECT
        customer_id,
        MAX(gender) AS gender,
        ROUND(AVG(age), 1) AS average_age
    FROM retail_sales_clean
    GROUP BY customer_id
)
SELECT
    spending.customer_id,
    profiles.gender,
    profiles.average_age,
    spending.total_revenue
FROM customer_spending AS spending
INNER JOIN customer_profiles AS profiles
    ON profiles.customer_id = spending.customer_id
ORDER BY spending.total_revenue DESC
LIMIT 10;

--- ADVANCED ANALYSIS ---
USE retail_sales_analysis;

-- RANK gives tied categories the same rank and leaves a gap after a tie.
WITH category_revenue AS (
    SELECT product_category, SUM(total_sale) AS revenue
    FROM retail_sales_clean
    GROUP BY product_category
)
SELECT
    product_category,
    revenue,
    RANK() OVER (ORDER BY revenue DESC) AS revenue_rank
FROM category_revenue;

-- DENSE_RANK ranks customers by spending without gaps after ties.
WITH customer_revenue AS (
    SELECT customer_id, SUM(total_sale) AS revenue
    FROM retail_sales_clean
    GROUP BY customer_id
)
SELECT
    customer_id,
    revenue,
    DENSE_RANK() OVER (ORDER BY revenue DESC) AS customer_rank
FROM customer_revenue
ORDER BY customer_rank, customer_id;

-- ROW_NUMBER numbers each customer's transactions from oldest to newest.
SELECT
    customer_id,
    transaction_id,
    sale_date,
    total_sale,
    ROW_NUMBER() OVER (
        PARTITION BY customer_id
        ORDER BY sale_date, sale_time, transaction_id
    ) AS customer_transaction_number
FROM retail_sales_clean;

-- A running total shows cumulative sales over time.
WITH daily_revenue AS (
    SELECT sale_date, SUM(total_sale) AS revenue
    FROM retail_sales_clean
    GROUP BY sale_date
)
SELECT
    sale_date,
    revenue,
    SUM(revenue) OVER (
        ORDER BY sale_date
        ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW
    ) AS running_revenue
FROM daily_revenue
ORDER BY sale_date;

-- LAG compares each month with the previous month.
WITH monthly_revenue AS (
    SELECT
        CAST(DATE_FORMAT(sale_date, '%Y-%m-01') AS DATE) AS month_start,
        SUM(total_sale) AS revenue
    FROM retail_sales_clean
    GROUP BY CAST(DATE_FORMAT(sale_date, '%Y-%m-01') AS DATE)
),
monthly_comparison AS (
    SELECT
        month_start,
        revenue,
        LAG(revenue) OVER (ORDER BY month_start) AS previous_month_revenue
    FROM monthly_revenue
)
SELECT
    month_start,
    revenue,
    previous_month_revenue,
    revenue - previous_month_revenue AS revenue_change,
    ROUND(
        100 * (revenue - previous_month_revenue)
            / NULLIF(previous_month_revenue, 0),
        2
    ) AS revenue_change_percent
FROM monthly_comparison
ORDER BY month_start;
