# Retail Sales Analysis Using MySQL

## Project Overview

This project focuses on analyzing retail sales data using MySQL. The main objective is to clean raw sales data, perform SQL-based analysis, understand customer purchasing behavior, and identify sales trends.

## Tools & Technologies

- MySQL
- MySQL Workbench
- SQL

## Database Details

**Database Name:** `retail_sales_analysis`

**Tables:**
- `retail_sales_raw` – Stores the imported raw sales data.
- `retail_sales_clean` – Stores cleaned and standardized sales data.

## Project Workflow

### 1. Database Creation
- Created the retail sales database.
- Created raw and cleaned data tables.
- Defined appropriate data types, primary keys, and indexes.

### 2. Data Cleaning
- Checked missing and blank values.
- Identified duplicate transaction IDs.
- Standardized gender values.
- Standardized product categories.
- Converted date and time columns.
- Validated quantity, price, and total sales.
- Removed invalid and duplicate records from the cleaned dataset.

### 3. Basic SQL Analysis
Used:
- SELECT
- WHERE
- DISTINCT
- ORDER BY
- COUNT()
- SUM()
- AVG()
- MIN()
- MAX()

### 4. Intermediate SQL Analysis
Used:
- GROUP BY
- HAVING
- CASE statements
- Date functions
- String functions
- Subqueries
- Common Table Expressions (CTEs)
- INNER JOIN

### 5. Advanced SQL Analysis
Used:
- RANK()
- DENSE_RANK()
- ROW_NUMBER()
- SUM() OVER()
- LAG()
- Running totals
- Month-over-month revenue comparison

## Key Business Questions

1. What is the total retail revenue?
2. Which product categories generate the highest revenue?
3. How many transactions and unique customers are there?
4. What is the average transaction value?
5. Which customers generate the highest revenue?
6. How does customer spending vary by age group?
7. How does monthly revenue change over time?
8. What is the cumulative revenue trend?
9. How do monthly sales compare with the previous month?

## Key Learnings

- Practical experience with MySQL database management.
- Data cleaning and data validation.
- Writing basic, intermediate, and advanced SQL queries.
- Analyzing customer purchasing patterns.
- Applying SQL window functions.
- Generating business insights from retail sales data.

## How to Run the Project

1. Download or clone this repository.
2. Open MySQL Workbench.
3. Open `retail_sales_analysis.sql`.
4. Import the retail sales CSV into the `retail_sales_raw` table.
5. Execute the SQL script section by section.
6. Review the analysis results.

**Requirement:** MySQL 8.0 or later.

## Author

**Vinod Kumar Ramadurgam**

Aspiring Data Analyst

Skills: MySQL, SQL, Python, Excel, Power BI, Tableau.
