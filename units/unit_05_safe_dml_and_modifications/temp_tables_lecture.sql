-- ============================================================================
-- TEMPORARY TABLES FOR DATA ANALYSIS - LECTURE EXAMPLE (CONDENSED)
-- ============================================================================
-- Perfect for in-class demo: ~50 lines, 3 complete examples
-- Time: ~10 minutes to run and discuss
-- ============================================================================

-- ============================================================================
-- EXAMPLE 1: SIMPLE STAGING - Filter & Analyze
-- ============================================================================

-- Problem: Analyze sales performance just for the Operations department
-- Solution: Create a temp table to isolate the analysis

CREATE TEMP TABLE temp_ops_employees AS
  SELECT employee_id, first_name || ' ' || last_name AS name, salary, 
         hire_date, EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM hire_date) AS tenure
  FROM employees
  WHERE department = 'Operations' AND is_active = TRUE;

-- View the staging table
SELECT * FROM temp_ops_employees;

-- Analyze it (clean, simple query - no messy filtering needed)
SELECT name, salary, tenure,
       ROUND(AVG(salary) OVER (), 2) AS dept_avg,
       ROUND(salary - AVG(salary) OVER (), 2) AS vs_avg
FROM temp_ops_employees
ORDER BY salary DESC;

-- ============================================================================
-- EXAMPLE 2: DATA VALIDATION - Clean dirty incoming data
-- ============================================================================

-- Problem: Vendor sends messy product data with bad formatting
-- Solution: Validate & clean in a temp table before inserting to production

CREATE TEMP TABLE temp_vendor_import (
  sku VARCHAR(50),
  product_name VARCHAR(100),
  price_str VARCHAR(50),   -- " $45.99 "  <- dirty formatting
  qty_str VARCHAR(50)      -- " 100 "    <- dirty formatting
);

-- Insert sample dirty data
INSERT INTO temp_vendor_import VALUES
  ('PROD-001', '  Wireless Mouse  ', ' $45.99 ', ' 120 '),
  ('PROD-002', 'USB Hub', '$79.50', '85'),
  ('PROD-ERR', 'Bad Product', 'INVALID', 'ABC');

-- Create cleaned version with validation
CREATE TEMP TABLE temp_vendor_clean AS
  SELECT 
    sku,
    TRIM(product_name) AS product_name,
    CASE 
      WHEN price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$' 
        THEN CAST(TRIM(BOTH ' $' FROM price_str) AS NUMERIC(10,2))
      ELSE NULL
    END AS price,
    CASE 
      WHEN qty_str ~ '^\s*[0-9]+\s*$'
        THEN CAST(TRIM(qty_str) AS INT)
      ELSE NULL
    END AS qty,
    CASE 
      WHEN price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$' AND qty_str ~ '^\s*[0-9]+\s*$'
      THEN 'VALID' 
      ELSE 'INVALID' 
    END AS status
  FROM temp_vendor_import;

-- Show what's ready for production
SELECT sku, product_name, price, qty FROM temp_vendor_clean WHERE status = 'VALID';

-- Show what failed (for manual review)
SELECT sku, product_name, status FROM temp_vendor_clean WHERE status = 'INVALID';

-- ============================================================================
-- EXAMPLE 3: MULTI-STAGE ANALYSIS - Build complexity step by step
-- ============================================================================

-- Problem: Find which employees are retention risks
--   (High tenure + below-average pay = flight risk)
-- Solution: Build analysis in stages with temp tables

-- Stage 1: Calculate department salary averages
  SELECT department, AVG(salary) AS avg_sal, COUNT(*) AS emp_count
  into TEMP  temp_dept_avg
  FROM employees
  WHERE is_active = TRUE AND department IS NOT NULL
  GROUP BY department;

-- Stage 2: Compare individuals to their department average
CREATE TEMP TABLE temp_salary_analysis AS
  SELECT e.employee_id, 
         e.first_name || ' ' || e.last_name AS name,
         e.department,
         e.salary,
         d.avg_sal,
         ROUND(salary - d.avg_sal, 2) AS salary_gap,
         EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM e.hire_date) AS tenure
  FROM employees e
  JOIN temp_dept_avg d ON e.department = d.department
  WHERE e.is_active = TRUE;

-- Stage 3: Score retention risk (high tenure + underpaid = risk)
CREATE TEMP TABLE temp_retention_risk AS
  SELECT name, department, tenure, salary, salary_gap,
         (tenure * 5) + CASE WHEN salary_gap < -10000 THEN 50 ELSE 0 END AS risk_score
  FROM temp_salary_analysis
  WHERE tenure > 0 AND salary_gap < 0
  ORDER BY risk_score DESC;

-- View the final result
SELECT * FROM temp_retention_risk LIMIT 5;

-- ============================================================================
-- KEY TAKEAWAYS
-- ============================================================================
--
-- 1. SAFETY: Changes in temp tables don't affect production tables
--    → Easy to test, easy to rollback (just drop temp table)
--
-- 2. CLARITY: Named temp tables make your logic transparent
--    → Better than nested subqueries → easier to debug
--
-- 3. EFFICIENCY: Build complex analysis step-by-step
--    → Each stage can be verified independently
--    → Errors easier to locate and fix
--
-- 4. REUSABILITY: Reference same temp table in multiple queries
--    → Avoids recalculating intermediate results
--
-- Cleanup (automatic at session end, but can do manually):
-- DROP TABLE IF EXISTS temp_ops_employees;
-- DROP TABLE IF EXISTS temp_vendor_import;
-- DROP TABLE IF EXISTS temp_vendor_clean;
-- DROP TABLE IF EXISTS temp_dept_avg;
-- DROP TABLE IF EXISTS temp_salary_analysis;
-- DROP TABLE IF EXISTS temp_retention_risk;

-- ============================================================================
