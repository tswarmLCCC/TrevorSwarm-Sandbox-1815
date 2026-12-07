-- ============================================================================
-- TEMPORARY TABLES EXERCISE - SOLUTIONS & ANSWERS
-- ============================================================================
--
-- This file provides answers to the practice questions in the exercise.
-- Instructors can use this as a grading key and to verify student work.
--
-- ============================================================================

-- Verify temp tables still exist (if running this immediately after exercise)
-- If not, they've been auto-dropped. Run temp_tables_exercise.sql first.

-- ============================================================================
-- SCENARIO 1: COMPENSATION ANALYSIS - PRACTICE QUESTIONS & ANSWERS
-- ============================================================================

-- QUESTION 1: Which department has the highest salary variance?

-- ANSWER:
SELECT 
  department,
  salary_range,
  salary_stddev,
  emp_count
FROM temp_dept_salary_stats
ORDER BY salary_range DESC
LIMIT 1;

-- Expected result: Sales department with $92,000 range ($58K to $150K)
-- This makes sense because Nathan MacKinnon ($150K top performer) drives up variance


-- ============================================================================
-- QUESTION 2: Identify 2-3 employees flagged as retention risks. Why?

-- ANSWER:
SELECT 
  employee_id,
  employee_name,
  department,
  years_employed,
  salary,
  avg_salary,
  ROUND(avg_salary - salary, 2) AS underpayment,
  tenure_score,
  underpay_score,
  retention_risk_score
FROM temp_retention_scoring
WHERE retention_risk_score > 50
ORDER BY retention_risk_score DESC
LIMIT 3;

-- Expected results may include:
-- - Nathan MacKinnon (Sales, $150K): High score due to tenure + high salary
-- - Waldo Butters (Research, $82K): Underpaid vs dept average, moderate tenure
-- - Melinoë Underworld (Research, $74K): Significantly underpaid
--
-- RETENTION RISK INTERPRETATION:
-- High tenure + below-average pay = flight risk (may leave for better opportunity)
-- These employees have organizational knowledge and need competitive compensation


-- ============================================================================
-- QUESTION 3: What is the median salary in each department?

-- ANSWER:
SELECT 
  department,
  ROUND(median_salary, 2) AS median_salary,
  ROUND(avg_salary, 2) AS average_salary,
  ROUND(median_salary - avg_salary, 2) AS median_vs_mean
FROM temp_dept_salary_stats
ORDER BY median_salary DESC;

-- Analysis:
-- - If median > mean: Distribution is left-skewed (high outliers pull mean up)
-- - If median < mean: Distribution is right-skewed (low outliers pull mean down)


-- ============================================================================
-- SCENARIO 2: DATA QUALITY VALIDATION - PRACTICE QUESTIONS & ANSWERS
-- ============================================================================

-- QUESTION 1: How many vendor records failed validation?

-- ANSWER:
SELECT 
  validation_status,
  COUNT(*) AS record_count,
  ROUND(100.0 * COUNT(*) / (SELECT COUNT(*) FROM temp_vendor_cleaned), 2) AS percent
FROM temp_vendor_cleaned
GROUP BY validation_status;

-- Expected: 2 invalid records out of 7 (28.6% invalid rate)
-- This is concerning - real-world feeds often have higher error rates


-- ============================================================================
-- QUESTION 2: What are the most common data quality issues?

-- ANSWER:
SELECT 
  validation_error,
  COUNT(*) AS error_count
FROM temp_vendor_cleaned
WHERE validation_status = 'INVALID'
GROUP BY validation_error
ORDER BY error_count DESC;

-- Expected: "Invalid price format" (2 records)
-- Root cause analysis:
-- - VP-2024-ERR-001: "NOT_A_PRICE" doesn't match currency pattern
-- - VP-2024-ERR-002: "$" alone is not a valid price


-- ============================================================================
-- QUESTION 3: What percentage of vendor feed records are usable?

-- ANSWER:
SELECT 
  ROUND(100.0 * SUM(CASE WHEN validation_status = 'VALID' THEN 1 ELSE 0 END) 
    / COUNT(*), 2) AS usable_percent
FROM temp_vendor_cleaned;

-- Expected: 71.4% usable (5 out of 7 records)
-- In production, you'd want >95% usability or investigate upstream data quality


-- ============================================================================
-- SCENARIO 3: SALES PERFORMANCE ANALYSIS - PRACTICE QUESTIONS & ANSWERS
-- ============================================================================

-- QUESTION 1: Who is the top-performing salesperson by revenue? By orders?

-- ANSWER - Revenue:
SELECT 
  employee_id,
  employee_name,
  total_revenue,
  orders_processed,
  avg_revenue_per_order
FROM temp_employee_sales_performance
ORDER BY total_revenue DESC
LIMIT 1;

-- Expected: Yennefer Vengerberg with $848.00 total revenue


-- ANSWER - Orders:
SELECT 
  employee_id,
  employee_name,
  orders_processed,
  total_revenue,
  avg_revenue_per_order
FROM temp_employee_sales_performance
ORDER BY orders_processed DESC
LIMIT 1;

-- Expected: Claire Beauchamp or multiple employees with 1 order each
-- (Small sample size - real data would show clearer patterns)


-- ============================================================================
-- QUESTION 2: Which product category generates the most revenue?

-- ANSWER:
SELECT 
  category,
  SUM(total_revenue) AS category_revenue,
  COUNT(*) AS product_count,
  ROUND(AVG(total_revenue), 2) AS avg_product_revenue
FROM temp_product_performance
WHERE total_revenue IS NOT NULL
GROUP BY category
ORDER BY category_revenue DESC;

-- Expected: Audio or Gaming category likely leads revenue
-- (Depends on actual product data in your database)


-- ============================================================================
-- QUESTION 3: Which location has the strongest performance?

-- ANSWER:
SELECT 
  city,
  state,
  total_location_revenue,
  total_orders,
  avg_order_value,
  employees_in_location,
  ROUND(total_location_revenue / employees_in_location, 2) AS revenue_per_employee
FROM temp_location_performance
ORDER BY total_location_revenue DESC
LIMIT 1;

-- Expected: Cheyenne, WY with highest total revenue
-- Analysis:
-- - Absolute revenue (volume) vs. per-employee efficiency (quality)
-- - Cheyenne has most employees, so higher total revenue makes sense
-- - Compare "revenue_per_employee" to see which location is most productive


-- ============================================================================
-- QUESTION 4: What is the average order value across all transactions?

-- ANSWER:
SELECT 
  ROUND(AVG(line_total), 2) AS avg_transaction_value,
  ROUND(SUM(line_total) / COUNT(DISTINCT order_id), 2) AS avg_per_order,
  COUNT(*) AS total_line_items,
  COUNT(DISTINCT order_id) AS total_orders,
  ROUND(SUM(line_total), 2) AS total_revenue
FROM temp_sales_transactions;

-- Expected: ~$130-150 average transaction value
-- Note: "avg_transaction_value" = average line item
--       "avg_per_order" = average total per order (includes multi-item orders)


-- ============================================================================
-- ETL WORKFLOW QUESTION: Describe validation process before promotion
-- ============================================================================

-- ANSWER: Best practice ETL workflow
--
-- Step 1: Load Raw Data
--   CREATE TEMP TABLE stage_1_raw_import AS
--   SELECT * FROM external_api_feed;
--
-- Step 2: Validate Format & Type
--   CREATE TEMP TABLE stage_2_validated AS
--   SELECT * FROM stage_1_raw_import
--   WHERE price_string ~ '^\$?[0-9]+\.[0-9]{2}$'
--     AND quantity_string ~ '^[0-9]+$';
--
-- Step 3: Clean & Transform
--   CREATE TEMP TABLE stage_3_cleaned AS
--   SELECT 
--     product_id,
--     TRIM(product_name) AS product_name,
--     CAST(TRIM('$' FROM price_string) AS NUMERIC) AS price,
--     CAST(quantity_string AS INT) AS quantity
--   FROM stage_2_validated;
--
-- Step 4: Data Quality Checks
--   SELECT * FROM stage_3_cleaned
--   WHERE price < 0 OR price > 100000        -- Sanity check on price range
--     OR quantity < 0 OR quantity > 1000000   -- Sanity check on qty
--     OR product_name IS NULL OR product_name = '';
--
-- Step 5: Detect Duplicates & Issues
--   CREATE TEMP TABLE stage_4_deduplicated AS
--   SELECT DISTINCT ON (product_id) *
--   FROM stage_3_cleaned
--   ORDER BY product_id;
--
-- Step 6: Promote to Production
--   INSERT INTO products (product_name, price, quantity)
--   SELECT product_name, price, quantity FROM stage_4_deduplicated
--   WHERE NOT EXISTS (SELECT 1 FROM products p WHERE p.product_id = ...);
--   COMMIT;


-- ============================================================================
-- WHY TEMP TABLES ARE SAFER THAN DIRECT INSERTION
-- ============================================================================

-- ANSWER: Benefits of staging table approach

-- Benefit 1: Validation Before Modification
--   ✓ Bad data caught in temp table, not production
--   ✓ Easy to rollback (just drop temp table)
--   ✗ Direct INSERT might corrupt production data

-- Benefit 2: Visibility into Data Issues
--   ✓ Can query raw, validated, and cleaned versions
--   ✓ Easy to debug where data failed validation
--   ✗ Direct INSERT requires looking at logs

-- Benefit 3: Team Collaboration
--   ✓ Other analysts can query temp tables to review
--   ✓ Can coordinate before committing to production
--   ✗ Direct INSERT is "done" before others can review

-- Benefit 4: Audit Trail
--   ✓ Temp tables document transformation steps
--   ✓ Can explain why certain records were rejected
--   ✗ Direct INSERT leaves no trace of bad data

-- Benefit 5: Testability
--   ✓ Can test validation rules with intentionally bad data
--   ✓ Can adjust rules without affecting production
--   ✗ Direct INSERT is high-stakes (live data at risk)


-- ============================================================================
-- CHALLENGE EXTENSIONS FOR ADVANCED STUDENTS
-- ============================================================================

-- EXTENSION 1 (Scenario 1): Peer Comparison
-- For each employee, show how their salary compares to department median

CREATE TEMP TABLE ext1_peer_comparison AS
SELECT 
  e.employee_id,
  e.first_name || ' ' || e.last_name AS employee_name,
  e.department,
  e.salary,
  d.median_salary,
  ROUND(e.salary - d.median_salary, 2) AS vs_median,
  ROUND(100.0 * (e.salary - d.median_salary) / d.median_salary, 2) AS percent_vs_median,
  CASE 
    WHEN e.salary > d.median_salary * 1.15 THEN 'Significantly Above Median'
    WHEN e.salary > d.median_salary * 1.05 THEN 'Above Median'
    WHEN e.salary < d.median_salary * 0.95 THEN 'Below Median'
    WHEN e.salary < d.median_salary * 0.85 THEN 'Significantly Below Median'
    ELSE 'At Median'
  END AS peer_position
FROM temp_active_employees e
JOIN temp_dept_salary_stats d ON e.department = d.department;

SELECT * FROM ext1_peer_comparison ORDER BY department, vs_median DESC;


-- ============================================================================
-- EXTENSION 2 (Scenario 2): Duplicate Detection
-- Find products with similar names that might need consolidation

-- Example: If vendor sent both "Wireless Mouse" and "Mouse Wireless"
-- we'd want to flag these as potential duplicates

CREATE TEMP TABLE ext2_vendor_duplicates AS
SELECT 
  v1.vendor_product_id,
  v1.product_name,
  v2.vendor_product_id AS potential_duplicate_id,
  v2.product_name AS potential_duplicate_name
FROM temp_vendor_cleaned v1
JOIN temp_vendor_cleaned v2 
  ON v1.vendor_product_id < v2.vendor_product_id
  AND SIMILARITY(UPPER(v1.product_name), UPPER(v2.product_name)) > 0.8
  AND v1.validation_status = 'VALID'
  AND v2.validation_status = 'VALID';

-- Note: SIMILARITY() function available in PostgreSQL with pg_trgm extension
-- For the basic exercise, this is an extension concept


-- ============================================================================
-- EXTENSION 3 (Scenario 3): Sales Ranking
-- Create a comprehensive ranking that combines multiple KPIs

CREATE TEMP TABLE ext3_salesperson_ranking AS
SELECT 
  employee_id,
  employee_name,
  -- Individual KPI rankings
  RANK() OVER (ORDER BY total_revenue DESC) AS revenue_rank,
  RANK() OVER (ORDER BY orders_processed DESC) AS order_volume_rank,
  RANK() OVER (ORDER BY avg_revenue_per_order DESC) AS order_value_rank,
  -- Composite score (equal weighting)
  ROUND(
    (RANK() OVER (ORDER BY total_revenue DESC)::FLOAT +
     RANK() OVER (ORDER BY orders_processed DESC)::FLOAT +
     RANK() OVER (ORDER BY avg_revenue_per_order DESC)::FLOAT) / 3,
    1
  ) AS composite_rank,
  -- Performance tier
  CASE 
    WHEN RANK() OVER (ORDER BY total_revenue DESC) <= 3 THEN 'Top Tier'
    WHEN RANK() OVER (ORDER BY total_revenue DESC) <= 10 THEN 'Strong Performer'
    ELSE 'Developing'
  END AS performance_tier
FROM temp_employee_sales_performance;

SELECT * FROM ext3_salesperson_ranking ORDER BY composite_rank;


-- ============================================================================
-- GRADING RUBRIC FOR STUDENT EXERCISES
-- ============================================================================

/*
SCENARIO 1 EVALUATION:
□ Correctly identified highest salary variance department (Sales)
□ Identified at least 2-3 retention risk employees with valid explanation
□ Correctly computed median salaries for each department
□ Explained why tenure + underpayment = retention risk

SCENARIO 2 EVALUATION:
□ Correctly identified 2 invalid vendor records
□ Explained data quality issues (invalid price format, etc.)
□ Calculated percentage of usable records (71.4%)
□ Described ETL workflow with multiple validation stages
□ Explained safety advantages of staging table approach

SCENARIO 3 EVALUATION:
□ Correctly identified top revenue employee (Yennefer Vengerberg, $848)
□ Correctly identified top revenue-generating product (Steam Deck OLED)
□ Correctly identified strongest location (Cheyenne, WY)
□ Correctly calculated average transaction values
□ Demonstrated understanding of multi-stage aggregation

OVERALL:
□ Used temp tables appropriately (not regular tables)
□ Added meaningful comments explaining business logic
□ Verified results at each stage
□ Avoided unnecessary complexity
□ Demonstrated SQL proficiency (JOINs, aggregations, CASE statements)

BONUS POINTS:
□ Completed extension challenges (peer comparison, duplicate detection, ranking)
□ Added additional analysis queries beyond minimum requirements
□ Explained real-world applications of temp tables
□ Discussed performance implications
*/

-- ============================================================================
-- END OF SOLUTIONS GUIDE
-- ============================================================================
