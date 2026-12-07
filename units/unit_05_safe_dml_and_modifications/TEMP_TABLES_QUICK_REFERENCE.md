# Temporary Tables - Quick Reference

## Basic Syntax

```sql
-- Create a temp table from a SELECT query
CREATE TEMP TABLE temp_table_name AS
SELECT * FROM source_table WHERE conditions;

-- Create a temp table with explicit structure
CREATE TEMP TABLE temp_table_name (
  col1 VARCHAR(100),
  col2 INT,
  col3 DECIMAL(10,2)
);

-- Insert data into temp table
INSERT INTO temp_table_name VALUES (val1, val2, val3);

-- Drop temp table manually (auto-dropped at session end)
DROP TABLE IF EXISTS temp_table_name;
```

---

## Scenario 1: Compensation Analysis

### Stage 1: Active Employees
```sql
CREATE TEMP TABLE temp_active_employees AS
  SELECT 
    employee_id, first_name, last_name, department, salary,
    EXTRACT(YEAR FROM CURRENT_DATE) - EXTRACT(YEAR FROM hire_date) AS years_employed
  FROM employees
  WHERE is_active = TRUE;
```

### Stage 2: Department Statistics
```sql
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
  GROUP BY department;
```

### Stage 3: Outlier Detection
```sql
CREATE TEMP TABLE temp_salary_outliers AS
  SELECT 
    e.employee_id, e.first_name || ' ' || e.last_name AS employee_name,
    e.department, e.salary, d.avg_salary,
    e.salary - d.avg_salary AS salary_vs_avg,
    CASE 
      WHEN e.salary > d.avg_salary + 15000 THEN 'HIGH OUTLIER'
      WHEN e.salary < d.avg_salary - 10000 THEN 'LOW OUTLIER'
      ELSE 'IN RANGE'
    END AS outlier_status,
    e.years_employed
  FROM temp_active_employees e
  JOIN temp_dept_salary_stats d ON e.department = d.department;
```

### Stage 4: Retention Risk Scoring
```sql
CREATE TEMP TABLE temp_retention_scoring AS
  SELECT 
    o.employee_id, o.employee_name, o.department, o.years_employed,
    LEAST(o.years_employed * 5, 40) AS tenure_score,
    CASE 
      WHEN o.salary < o.avg_salary - 10000 THEN 40
      WHEN o.salary < o.avg_salary THEN 20
      ELSE 0
    END AS underpay_score,
    LEAST(o.years_employed * 5, 40) + 
    CASE 
      WHEN o.salary < o.avg_salary - 10000 THEN 40
      WHEN o.salary < o.avg_salary THEN 20
      ELSE 0
    END AS retention_risk_score
  FROM temp_salary_outliers o;

-- Query high-risk employees
SELECT * FROM temp_retention_scoring WHERE retention_risk_score > 50;
```

---

## Scenario 2: Data Validation & Cleaning

### Step 1: Raw Feed (Dirty Data)
```sql
CREATE TEMP TABLE temp_vendor_raw_feed (
  vendor_product_id VARCHAR(50),
  vendor_product_name VARCHAR(255),
  vendor_category VARCHAR(100),
  vendor_price_str VARCHAR(50),       -- "  $79.99  "
  vendor_qty_str VARCHAR(50),         -- " 45 "
  vendor_discontin_flag VARCHAR(10)   -- "Y", "N", "TRUE", etc
);

INSERT INTO temp_vendor_raw_feed VALUES
  ('VP-001', '  Wireless Mouse  ', 'Tech', ' $45.99 ', ' 120 ', 'N'),
  ('VP-002', 'USB Hub', 'Tech', 'NOT_A_PRICE', 'ABC', 'Y');  -- INVALID
```

### Step 2: Validation & Cleaning
```sql
CREATE TEMP TABLE temp_vendor_cleaned AS
  SELECT 
    vendor_product_id,
    TRIM(vendor_product_name) AS product_name,
    TRIM(vendor_category) AS category,
    
    -- Validate price format and convert
    CASE 
      WHEN vendor_price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$'
        THEN CAST(TRIM(BOTH ' $' FROM vendor_price_str) AS NUMERIC(10, 2))
      ELSE NULL
    END AS cleaned_price,
    
    -- Validate quantity and convert
    CASE 
      WHEN vendor_qty_str ~ '^\s*[0-9]+\s*$'
        THEN CAST(TRIM(vendor_qty_str) AS INT)
      ELSE NULL
    END AS cleaned_qty,
    
    -- Parse discontinuation flag
    CASE 
      WHEN UPPER(TRIM(vendor_discontin_flag)) IN ('Y', 'TRUE', '1') THEN TRUE
      WHEN UPPER(TRIM(vendor_discontin_flag)) IN ('N', 'FALSE', '0') THEN FALSE
      ELSE NULL
    END AS is_discontinued,
    
    -- Mark validation status
    CASE 
      WHEN vendor_price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$'
        AND vendor_qty_str ~ '^\s*[0-9]+\s*$'
        AND UPPER(TRIM(vendor_discontin_flag)) IN ('Y', 'TRUE', '1', 'N', 'FALSE', '0')
      THEN 'VALID'
      ELSE 'INVALID'
    END AS validation_status,
    
    CASE 
      WHEN vendor_price_str !~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$' THEN 'Invalid price'
      WHEN vendor_qty_str !~ '^\s*[0-9]+\s*$' THEN 'Invalid quantity'
      ELSE NULL
    END AS validation_error
  FROM temp_vendor_raw_feed;

-- View only valid records
SELECT * FROM temp_vendor_cleaned WHERE validation_status = 'VALID';

-- View invalid records for manual review
SELECT * FROM temp_vendor_cleaned WHERE validation_status = 'INVALID';
```

---

## Scenario 3: Sales Warehouse

### Base Fact Table
```sql
CREATE TEMP TABLE temp_sales_transactions AS
  SELECT 
    o.order_id, o.order_date,
    EXTRACT(YEAR FROM o.order_date) AS order_year,
    EXTRACT(MONTH FROM o.order_date) AS order_month,
    EXTRACT(QUARTER FROM o.order_date) AS order_quarter,
    ol.order_line_id, ol.product_id,
    p.product_name, p.category,
    ol.quantity, ol.unit_price,
    ol.quantity * ol.unit_price AS line_total,
    e.employee_id, e.first_name || ' ' || e.last_name AS employee_name,
    e.department, l.city, l.state
  FROM orders o
  JOIN order_lines ol ON o.order_id = ol.order_id
  JOIN products p ON ol.product_id = p.product_id
  JOIN employees e ON o.employee_id = e.employee_id
  JOIN locations l ON e.location_id = l.location_id;
```

### Employee Performance Metrics
```sql
CREATE TEMP TABLE temp_employee_sales_performance AS
  SELECT 
    employee_id, employee_name, department,
    COUNT(DISTINCT order_id) AS orders_processed,
    COUNT(DISTINCT product_id) AS unique_products_sold,
    SUM(quantity) AS total_items_sold,
    SUM(line_total) AS total_revenue,
    ROUND(AVG(line_total), 2) AS avg_order_value,
    ROUND(SUM(line_total) / COUNT(DISTINCT order_id), 2) AS avg_revenue_per_order
  FROM temp_sales_transactions
  GROUP BY employee_id, employee_name, department
  ORDER BY total_revenue DESC;

-- View top performers
SELECT * FROM temp_employee_sales_performance LIMIT 10;
```

### Product Performance
```sql
CREATE TEMP TABLE temp_product_performance AS
  SELECT 
    p.product_id, p.product_name, p.category,
    COUNT(DISTINCT t.order_id) AS times_ordered,
    SUM(t.quantity) AS total_quantity_sold,
    SUM(t.line_total) AS total_revenue,
    ROUND(AVG(t.line_total), 2) AS avg_order_value
  FROM products p
  LEFT JOIN temp_sales_transactions t ON p.product_id = t.product_id
  GROUP BY p.product_id, p.product_name, p.category
  ORDER BY total_revenue DESC NULLS LAST;
```

### Geographic Performance
```sql
CREATE TEMP TABLE temp_location_performance AS
  SELECT 
    city, state,
    COUNT(DISTINCT employee_id) AS employees,
    COUNT(DISTINCT order_id) AS total_orders,
    SUM(line_total) AS total_revenue,
    ROUND(SUM(line_total) / COUNT(DISTINCT order_id), 2) AS avg_order_value
  FROM temp_sales_transactions
  GROUP BY city, state
  ORDER BY total_revenue DESC;
```

---

## Key SQL Functions

### Validation & Cleaning

| Function | Purpose | Example |
|----------|---------|---------|
| `TRIM()` | Remove leading/trailing spaces | `TRIM('  hello  ')` → `'hello'` |
| `LTRIM()` / `RTRIM()` | Remove left/right spaces | `LTRIM('  hello')` → `'hello'` |
| `UPPER()` / `LOWER()` | Change case | `UPPER('hello')` → `'HELLO'` |
| `SUBSTR()` | Extract substring | `SUBSTR('hello', 1, 3)` → `'hel'` |
| `REPLACE()` | Replace text | `REPLACE('$45.99', '$', '')` → `'45.99'` |
| `CAST()` | Type conversion | `CAST('45.99' AS NUMERIC)` |
| `~` | Regex match | `'$45.99' ~ '^\$?[0-9]+\.[0-9]{2}$'` |
| `!~` | Regex NOT match | `'abc' !~ '^[0-9]+$'` |

### Aggregation & Analysis

| Function | Purpose | Example |
|----------|---------|---------|
| `COUNT()` | Count rows | `COUNT(*)` |
| `COUNT(DISTINCT col)` | Count unique | `COUNT(DISTINCT customer_id)` |
| `SUM()` | Total | `SUM(quantity)` |
| `AVG()` | Average | `AVG(salary)` |
| `MIN()` / `MAX()` | Min/max | `MIN(price)`, `MAX(salary)` |
| `PERCENTILE_CONT()` | Percentiles | `PERCENTILE_CONT(0.5) WITHIN GROUP (ORDER BY salary)` |
| `STDDEV_POP()` | Population stddev | `STDDEV_POP(salary)` |
| `STDDEV_SAMP()` | Sample stddev | `STDDEV_SAMP(salary)` |

### Date/Time

| Function | Purpose | Example |
|----------|---------|---------|
| `EXTRACT()` | Extract part of date | `EXTRACT(YEAR FROM hire_date)` |
| `CURRENT_DATE` | Today | `CURRENT_DATE` |
| `AGE()` | Calculate age | `AGE(CURRENT_DATE, birth_date)` |

### Conditional Logic

| Construct | Purpose | Example |
|-----------|---------|---------|
| `CASE WHEN` | If/else | `CASE WHEN salary > 100000 THEN 'High' ELSE 'Low' END` |
| `COALESCE()` | Return first non-null | `COALESCE(bonus, 0)` |
| `NULLIF()` | Convert to null | `NULLIF(col1, col2)` |

---

## Regex Pattern Examples

```sql
-- Valid price: "$45.99", "45.99", " $45.99 ", etc
vendor_price_str ~ '^\s*\$?\s*[0-9]+(\.[0-9]{2})?\s*$'

-- Valid integer quantity: "45", " 45 ", etc
vendor_qty_str ~ '^\s*[0-9]+\s*$'

-- Valid email pattern
email ~ '^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$'

-- Valid phone: "555-1234" or "555-123-4567"
phone ~ '^\d{3}-\d{3,4}(-\d{4})?$'

-- Valid date: "2024-01-15"
date_str ~ '^\d{4}-\d{2}-\d{2}$'

-- Valid ZIP code: "12345" or "12345-6789"
zip ~ '^\d{5}(-\d{4})?$'
```

---

## Common Patterns

### Pattern 1: Data Pipeline (Stage by Stage)
```
Raw Data → Filter → Transform → Aggregate → Analyze
  (Temp 1)   (Temp 2)  (Temp 3)   (Temp 4)    (Query)
```

### Pattern 2: Validation Pipeline
```
Raw Feed → Validate → Flag Issues → Review Invalid
(Temp 1)   (Temp 2)   (Queries)    (Manual Action)
```

### Pattern 3: Denormalization for Analytics
```
Multiple Normalized Tables → Join → Denormalized Fact Table → Analysis
  (Orders, Employees, etc)      (Temp 1)               (Queries)
```

### Pattern 4: Metrics Computation
```
Raw Transactions → Aggregate Level 1 → Aggregate Level 2 → Summary
   (Temp 1)        (Temp 2)            (Temp 3)            (Query)
```

---

## Tips & Tricks

### Verify Each Stage
```sql
-- Always check row counts and sample data
SELECT COUNT(*) FROM temp_table_name;
SELECT * FROM temp_table_name LIMIT 5;
```

### Use Descriptive Names
```sql
-- ✓ Good
CREATE TEMP TABLE temp_vendor_cleaned_and_validated AS ...
CREATE TEMP TABLE temp_employee_dept_salary_stats AS ...

-- ✗ Bad
CREATE TEMP TABLE t1 AS ...
CREATE TEMP TABLE tmp AS ...
```

### Document Your Logic
```sql
-- Example: Flag employees with retention risk
-- Criteria: >5 years tenure + salary <10% above minimum in dept
SELECT 
  employee_id,
  employee_name,
  'RETENTION_RISK' AS flag
FROM temp_active_employees e
WHERE years_employed > 5
  AND salary < (SELECT MIN(salary) * 1.10 FROM temp_active_employees e2 WHERE e2.department = e.department);
```

### Test Validation Rules
```sql
-- Create intentionally bad test data
INSERT INTO temp_vendor_raw_feed VALUES
  ('TEST-001', 'Good', 'Test', '$45.99', '100', 'N'),      -- Should be VALID
  ('TEST-002', 'Bad Price', 'Test', 'NOT_A_PRICE', '100', 'N'),  -- Should be INVALID
  ('TEST-003', 'Bad Qty', 'Test', '$45.99', 'ABC', 'N');   -- Should be INVALID
```

---

## When NOT to Use Temp Tables

- ✗ **Simple, one-off query**: Use a subquery or CTE instead
- ✗ **Needs to persist across sessions**: Use a regular table or view
- ✗ **Multiple tables need to see it**: Use a VIEW instead
- ✗ **Performance-critical with large data**: Consider MATERIALIZED VIEW

---

## Session Cleanup

```sql
-- Manual cleanup (optional - auto-dropped at session end)
DROP TABLE IF EXISTS temp_active_employees;
DROP TABLE IF EXISTS temp_dept_salary_stats;
DROP TABLE IF EXISTS temp_salary_outliers;
DROP TABLE IF EXISTS temp_retention_scoring;
DROP TABLE IF EXISTS temp_vendor_raw_feed;
DROP TABLE IF EXISTS temp_vendor_cleaned;
DROP TABLE IF EXISTS temp_sales_transactions;
DROP TABLE IF EXISTS temp_employee_sales_performance;
DROP TABLE IF EXISTS temp_product_performance;
DROP TABLE IF EXISTS temp_location_performance;
DROP TABLE IF EXISTS temp_executive_dashboard;
```

Or drop all temp tables at once:
```sql
DROP TABLE IF EXISTS temp_* CASCADE;
```
