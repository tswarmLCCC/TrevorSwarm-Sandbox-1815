-- ============================================================================
-- TEMPORARY TABLES FOR DATA ANALYSIS & ENGINEERING
-- Practical Exercise: Using Temp Tables for ETL, Analysis, and Data Staging
-- ============================================================================
--
-- LEARNING OBJECTIVES:
-- 1. Create and manage temporary tables for intermediate data processing
-- 2. Use temp tables to isolate complex transformations without affecting production
-- 3. Build multi-step ETL pipelines using staging tables
-- 4. Perform data quality checks on raw data before promotion to production
-- 5. Create analytical views that combine data from multiple sources
--
-- SCOPE:
-- This exercise covers three realistic scenarios using the employees, products,
-- locations, orders, and order_lines tables. Each scenario demonstrates how
-- temporary tables enable safe, efficient data engineering workflows.
--
-- ============================================================================
-- SCENARIO 1: COMPENSATION ANALYSIS & REPORTING
-- ============================================================================
--
-- BUSINESS PROBLEM:
-- HR wants to analyze compensation across departments to identify:
--   - Salary inequality within departments
--   - Outliers and anomalies
--   - Promotion/retention candidates
--
-- SOLUTION: Use temp tables to stage employee data, compute rolling statistics,
--           and flag anomalies without modifying the production employees table.
--
-- ============================================================================

-- STEP 1A: Create a staging temp table for active employees
--
-- Use a temp table to isolate employee records we're analyzing. This allows us
-- to apply filters and transformations without worrying about production data.
--
CREATE TEMP TABLE temp_active_employees AS
  SELECT 
    employee_id,
    first_name,
    last_name,
    department,
    title,
    salary,
    hire_date,
    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM hire_date) AS years_employed
  FROM employees
  WHERE is_active = TRUE;

-- Verify the temp table was created correctly
SELECT COUNT(*) AS active_employee_count FROM temp_active_employees;

-- ============================================================================
-- STEP 1B: Create a department-level statistics temp table
--
-- This temp table computes aggregate salary metrics per department.
-- These metrics will be used to identify outliers and trends.
--
CREATE TEMP TABLE temp_dept_salary_stats AS
  SELECT 
    department,
    COUNT(*) AS emp_count,
    AVG(salary) AS avg_salary,
    PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY salary) AS median_salary,
    MIN(salary) AS min_salary,
    MAX(salary) AS max_salary,
    STDDEV_POP(salary) AS salary_stddev,
    MAX(salary) - MIN(salary) AS salary_range
  FROM temp_active_employees
  WHERE department IS NOT NULL
  GROUP BY department
  ORDER BY avg_salary DESC;

-- View the salary statistics by department
SELECT * FROM temp_dept_salary_stats;

-- ============================================================================
-- STEP 1C: Identify compensation outliers
--
-- Join the employee staging table with departmental statistics to flag:
--   - Employees earning >$15K above departmental average (high outliers)
--   - Employees earning <$10K below departmental average (low outliers)
--
-- This analysis is useful for HR to investigate salary inequity.
--
CREATE TEMP TABLE temp_salary_outliers AS
  SELECT 
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee_name,
    e.department,
    e.title,
    e.salary,
    d.avg_salary,
    e.salary - d.avg_salary AS salary_vs_avg,
    CASE 
      WHEN e.salary > d.avg_salary + 15000 THEN 'HIGH OUTLIER'
      WHEN e.salary < d.avg_salary - 10000 THEN 'LOW OUTLIER'
      ELSE 'IN RANGE'
    END AS outlier_status,
    e.years_employed
  FROM temp_active_employees e
  JOIN temp_dept_salary_stats d ON e.department = d.department
  ORDER BY e.department, salary_vs_avg DESC;

-- View the outliers for HR review
SELECT * FROM temp_salary_outliers
WHERE outlier_status != 'IN RANGE';

-- ============================================================================
-- STEP 1D: Compute promotion/retention risk scoring
--
-- Combine tenure, compensation, and departmental metrics to score employees.
-- High-performing long-tenure employees with below-average pay are retention risks.
--
CREATE TEMP TABLE temp_retention_scoring AS
  SELECT 
    o.employee_id,
    o.employee_name,
    o.department,
    o.title,
    o.years_employed,
    o.salary,
    o.avg_salary,
    -- Score components (0-100 scale)
    LEAST(o.years_employed * 5, 40) AS tenure_score,
    CASE 
      WHEN o.salary < o.avg_salary - 10000 THEN 40
      WHEN o.salary < o.avg_salary THEN 20
      ELSE 0
    END AS underpay_score,
    -- Final retention risk score
    LEAST(o.years_employed * 5, 40) + 
    CASE 
      WHEN o.salary < o.avg_salary - 10000 THEN 40
      WHEN o.salary < o.avg_salary THEN 20
      ELSE 0
    END AS retention_risk_score
  FROM temp_salary_outliers o
  ORDER BY retention_risk_score DESC;

-- View high-risk retention candidates (score > 50)
SELECT 
  employee_id,
  employee_name,
  department,
  years_employed,
  salary,
  avg_salary,
  retention_risk_score
FROM temp_retention_scoring
WHERE retention_risk_score > 50
ORDER BY retention_risk_score DESC;

-- ============================================================================
-- SCENARIO 2: DATA QUALITY VALIDATION & ETL STAGING
-- ============================================================================
--
-- BUSINESS PROBLEM:
-- A partner vendor is sending product update feeds with dirty data:
--   - Inconsistent formatting (extra whitespace, currency symbols)
--   - Invalid numeric values
--   - Missing or malformed required fields
--
-- SOLUTION: Use a staging temp table to validate and cleanse data before
--           it reaches production. This prevents corrupt data from being inserted.
--
-- ============================================================================

-- STEP 2A: Create a raw staging temp table with incoming vendor data
--
-- This simulates loading unvalidated data from an external source.
-- Note the messy formatting: extra spaces, $ symbols, inconsistent types.
--
CREATE TEMP TABLE temp_vendor_raw_feed (
  vendor_product_id VARCHAR(50),
  vendor_product_name VARCHAR(255),
  vendor_category VARCHAR(100),
  vendor_price_str VARCHAR(50),
  vendor_qty_str VARCHAR(50),
  vendor_discontin_flag VARCHAR(10)
);

-- Insert sample dirty data from the vendor
INSERT INTO temp_vendor_raw_feed VALUES
  ('VP-2024-001', '  Premium Wireless Mouse  ', ' Computer Peripherals ', ' $45.99 ', ' 120 ', 'N'),
  ('VP-2024-002', 'USB-C Hub 7-in-1', 'Technology', '$79.50', '85', 'N'),
  ('VP-2024-003', '  Desktop Stand (Adjustable)  ', ' Office Furniture ', ' $125.00 ', '45', 'N'),
  ('VP-2024-ERR-001', 'INVALID RECORD', 'Test', 'NOT_A_PRICE', 'ABC', 'Y'),
  ('VP-2024-004', 'Mechanical Keyboard RGB', 'Electronics', '$199.99', '30', 'N'),
  ('VP-2024-005', '   Laptop Stand Aluminum  ', ' Computer Peripherals ', '  $89.95  ', '  200  ', 'N'),
  ('VP-2024-ERR-002', 'Broken Feed Record', 'Unknown', '$', 'null', NULL);

-- View the raw messy data
SELECT * FROM temp_vendor_raw_feed;

-- ============================================================================
-- STEP 2B: Create a validation & cleaning temp table
--
-- This table applies strict validation rules and cleans incoming data.
-- Invalid records are marked but not deleted (for audit trail purposes).
--
CREATE TEMP TABLE temp_vendor_cleaned AS
  SELECT 
    vendor_product_id,
    TRIM(vendor_product_name) AS product_name,
    TRIM(vendor_category) AS category,
    -- Clean price: remove $, spaces; validate numeric
    CASE 
      WHEN vendor_price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$' 
        THEN CAST(TRIM(BOTH ' $' FROM vendor_price_str) AS NUMERIC(10, 2))
      ELSE NULL
    END AS cleaned_price,
    -- Clean quantity: remove spaces; validate numeric
    CASE 
      WHEN vendor_qty_str ~ '^\s*[0-9]+\s*$'
        THEN CAST(TRIM(vendor_qty_str) AS INT)
      ELSE NULL
    END AS cleaned_qty,
    -- Clean discontinuation flag: convert to boolean
    CASE 
      WHEN UPPER(TRIM(vendor_discontin_flag)) IN ('Y', 'TRUE', '1') THEN TRUE
      WHEN UPPER(TRIM(vendor_discontin_flag)) IN ('N', 'FALSE', '0') THEN FALSE
      ELSE NULL
    END AS is_discontinued,
    -- Validation status: mark records with any NULL cleaned fields as invalid
    CASE 
      WHEN vendor_price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$'
        AND vendor_qty_str ~ '^\s*[0-9]+\s*$'
        AND UPPER(TRIM(vendor_discontin_flag)) IN ('Y', 'TRUE', '1', 'N', 'FALSE', '0')
      THEN 'VALID'
      ELSE 'INVALID'
    END AS validation_status,
    -- Reason for invalidity (if any)
    CASE 
      WHEN vendor_price_str !~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$' THEN 'Invalid price format'
      WHEN vendor_qty_str !~ '^\s*[0-9]+\s*$' THEN 'Invalid quantity format'
      WHEN UPPER(TRIM(vendor_discontin_flag)) NOT IN ('Y', 'TRUE', '1', 'N', 'FALSE', '0') THEN 'Invalid discontinuation flag'
      ELSE NULL
    END AS validation_error
  FROM temp_vendor_raw_feed;

-- View the cleaned and validated data
SELECT * FROM temp_vendor_cleaned
ORDER BY validation_status DESC;

-- View only valid records ready for production
SELECT 
  vendor_product_id,
  product_name,
  category,
  cleaned_price,
  cleaned_qty,
  is_discontinued
FROM temp_vendor_cleaned
WHERE validation_status = 'VALID';

-- View invalid records for manual review by data team
SELECT 
  vendor_product_id,
  product_name,
  category,
  validation_error
FROM temp_vendor_cleaned
WHERE validation_status = 'INVALID';

-- ============================================================================
-- SCENARIO 3: ANALYTICAL WAREHOUSE - SALES PERFORMANCE ANALYSIS
-- ============================================================================
--
-- BUSINESS PROBLEM:
-- Sales leadership wants a comprehensive dashboard showing:
--   - Sales performance by employee
--   - Revenue by product and location
--   - Year-over-year trends
--   - Top performers and products
--
-- SOLUTION: Build a multi-stage analytical warehouse using temp tables to
--           combine order, product, and employee data into a clean analysis.
--
-- ============================================================================

-- STEP 3A: Create a base fact table joining orders, order_lines, products, and employees
--
-- This single temp table denormalizes order-level data for analysis.
-- Computed columns include line totals, order counts per employee, etc.
--
CREATE TEMP TABLE temp_sales_transactions AS
  SELECT 
    o.order_id,
    o.order_date,
    EXTRACT(YEAR FROM o.order_date) AS order_year,
    EXTRACT(MONTH FROM o.order_date) AS order_month,
    EXTRACT(QUARTER FROM o.order_date) AS order_quarter,
    ol.order_line_id,
    ol.product_id,
    p.product_name,
    p.category,
    ol.quantity,
    ol.unit_price,
    ol.quantity * ol.unit_price AS line_total,
    e.employee_id,
    e.first_name || ' ' || e.last_name AS employee_name,
    e.department,
    e.title,
    l.city,
    l.state
  FROM orders o
  JOIN order_lines ol ON o.order_id = ol.order_id
  JOIN products p ON ol.product_id = p.product_id
  JOIN employees e ON o.employee_id = e.employee_id
  JOIN locations l ON e.location_id = l.location_id
  WHERE o.order_date IS NOT NULL;

-- Verify the fact table
SELECT COUNT(*) AS total_transactions FROM temp_sales_transactions;
SELECT COUNT(DISTINCT order_id) AS unique_orders FROM temp_sales_transactions;

-- ============================================================================
-- STEP 3B: Create employee-level sales performance metrics
--
-- Aggregate transactions to show each employee's sales performance.
--
CREATE TEMP TABLE temp_employee_sales_performance AS
  SELECT 
    employee_id,
    employee_name,
    department,
    title,
    COUNT(DISTINCT order_id) AS orders_processed,
    COUNT(DISTINCT product_id) AS unique_products_sold,
    SUM(quantity) AS total_items_sold,
    SUM(line_total) AS total_revenue,
    AVG(line_total) AS avg_order_value,
    MIN(order_date) AS first_sale_date,
    MAX(order_date) AS last_sale_date,
    ROUND(SUM(line_total) / COUNT(DISTINCT order_id), 2) AS avg_revenue_per_order
  FROM temp_sales_transactions
  GROUP BY employee_id, employee_name, department, title
  ORDER BY total_revenue DESC;

-- View top-performing employees by revenue
SELECT * FROM temp_employee_sales_performance LIMIT 10;

-- ============================================================================
-- STEP 3C: Create product-category performance metrics
--
-- Identify which products and categories drive the most revenue.
--
CREATE TEMP TABLE temp_product_performance AS
  SELECT 
    p.product_id,
    p.product_name,
    p.category,
    COUNT(DISTINCT t.order_id) AS times_ordered,
    SUM(t.quantity) AS total_quantity_sold,
    SUM(t.line_total) AS total_revenue,
    ROUND(AVG(t.line_total), 2) AS avg_order_value,
    ROUND(SUM(t.line_total) / COUNT(DISTINCT t.order_id), 2) AS avg_revenue_per_sale
  FROM products p
  LEFT JOIN temp_sales_transactions t ON p.product_id = t.product_id
  GROUP BY p.product_id, p.product_name, p.category
  ORDER BY total_revenue DESC NULLS LAST;

-- View top revenue-generating products
SELECT * FROM temp_product_performance
WHERE total_revenue IS NOT NULL
LIMIT 15;

-- ============================================================================
-- STEP 3D: Create geographic performance metrics by location
--
-- Show revenue performance by office location and state.
--
CREATE TEMP TABLE temp_location_performance AS
  SELECT 
    city,
    state,
    COUNT(DISTINCT employee_id) AS employees_in_location,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(quantity) AS total_items_sold,
    SUM(line_total) AS total_location_revenue,
    ROUND(AVG(line_total), 2) AS avg_transaction_value,
    ROUND(SUM(line_total) / COUNT(DISTINCT order_id), 2) AS avg_order_value
  FROM temp_sales_transactions
  GROUP BY city, state
  ORDER BY total_location_revenue DESC;

-- View location performance
SELECT * FROM temp_location_performance;

-- ============================================================================
-- STEP 3E: Executive summary dashboard combining all metrics
--
-- Create one final temp table that brings together key metrics for leadership.
--
CREATE TEMP TABLE temp_executive_dashboard AS
  SELECT 
    'Total Active Orders' AS metric_name,
    COUNT(DISTINCT order_id)::TEXT AS metric_value
  FROM temp_sales_transactions
  UNION ALL
  SELECT 
    'Total Revenue',
    ROUND(SUM(line_total), 2)::TEXT
  FROM temp_sales_transactions
  UNION ALL
  SELECT 
    'Top Employee by Revenue',
    (SELECT employee_name FROM temp_employee_sales_performance LIMIT 1)
  UNION ALL
  SELECT 
    'Top Product by Revenue',
    (SELECT product_name FROM temp_product_performance LIMIT 1)
  UNION ALL
  SELECT 
    'Top Location by Revenue',
    (SELECT city || ', ' || state FROM temp_location_performance LIMIT 1);

-- View the executive dashboard
SELECT * FROM temp_executive_dashboard;

-- ============================================================================
-- BONUS: COMPARISON QUERIES
-- ============================================================================
--
-- These queries demonstrate why temp tables are useful by showing how much
-- work would be required to do the same analysis without them.
--
-- ============================================================================

-- COMPARISON: Department salary comparison (uses temp tables)
--
-- This is much cleaner than a subquery approach and easier to read.
--
SELECT 
  e.first_name || ' ' || e.last_name AS employee_name,
  e.department,
  e.salary,
  d.avg_salary,
  ROUND(e.salary - d.avg_salary, 2) AS variance_from_avg
FROM temp_active_employees e
JOIN temp_dept_salary_stats d ON e.department = d.department
ORDER BY e.department, e.salary DESC;

-- COMPARISON: Without temp tables, the same query would require 
--             multiple nested subqueries or CTEs (harder to debug):
--
-- SELECT 
--   e.first_name || ' ' || e.last_name,
--   e.department,
--   e.salary,
--   (SELECT AVG(salary) FROM employees e2 
--    WHERE e2.department = e.department AND e2.is_active = TRUE) AS avg_salary,
--   e.salary - (SELECT AVG(salary) FROM employees e2 
--               WHERE e2.department = e.department AND e2.is_active = TRUE)
-- FROM employees e
-- WHERE e.is_active = TRUE;

-- ============================================================================
-- EXERCISE QUESTIONS FOR STUDENTS
-- ============================================================================
--
-- Answer these questions using the temp tables created above:
--
-- 1. DATA QUALITY:
--    - How many vendor records failed validation in Scenario 2?
--    - What are the most common data quality issues?
--    - What percentage of vendor feed records are usable?
--
-- 2. COMPENSATION ANALYSIS:
--    - Which department has the highest salary variance (range)?
--    - Identify 2-3 employees who are retention risks. Why?
--    - Which department has the lowest average salary?
--
-- 3. SALES PERFORMANCE:
--    - Who is the top-performing salesperson by revenue? By orders?
--    - Which product category generates the most revenue?
--    - Which location has the strongest performance?
--    - What is the average order value across all transactions?
--
-- 4. ETL WORKFLOW:
--    - Describe the step-by-step process for validating vendor data
--      before inserting into the products table.
--    - Why is using a temp table safer than directly inserting vendor data?
--    - How would you modify Scenario 2 to flag duplicates?
--
-- ============================================================================
-- CLEANUP (Optional)
-- ============================================================================
--
-- Temporary tables are automatically dropped at session end, but you can
-- explicitly drop them to free memory if needed:
--
-- DROP TABLE IF EXISTS temp_active_employees;
-- DROP TABLE IF EXISTS temp_dept_salary_stats;
-- DROP TABLE IF EXISTS temp_salary_outliers;
-- DROP TABLE IF EXISTS temp_retention_scoring;
-- DROP TABLE IF EXISTS temp_vendor_raw_feed;
-- DROP TABLE IF EXISTS temp_vendor_cleaned;
-- DROP TABLE IF EXISTS temp_sales_transactions;
-- DROP TABLE IF EXISTS temp_employee_sales_performance;
-- DROP TABLE IF EXISTS temp_product_performance;
-- DROP TABLE IF EXISTS temp_location_performance;
-- DROP TABLE IF EXISTS temp_executive_dashboard;
--
-- ============================================================================
