# Temporary Tables for Data Analysis & Engineering

## Overview

This exercise provides three realistic, production-like scenarios that demonstrate how to use temporary tables for:
- **Data Analysis**: Computing statistics, identifying outliers, and scoring
- **ETL (Extract-Transform-Load)**: Validating raw data before inserting into production
- **Data Warehousing**: Building multi-stage analytical pipelines

## Key Learning Outcomes

After completing this exercise, you will understand:

1. **Temp Table Basics**
   - How to create temporary tables with `CREATE TEMP TABLE`
   - Why temp tables don't persist across sessions
   - When temp tables are preferable to CTEs (Common Table Expressions)

2. **Multi-Stage Data Pipelines**
   - Building analysis through progressively refined staging tables
   - Using temp tables to isolate complex transformations
   - Avoiding production table modifications during analysis

3. **Data Validation & Quality**
   - Using regex patterns to validate incoming data
   - Flagging invalid records for manual review
   - Cleaning messy data (whitespace, currency symbols, type conversions)

4. **Analytical Transformations**
   - Aggregating data by different dimensions
   - Computing derived metrics and scores
   - Joining multiple staging tables to create comprehensive views

## Three Scenarios

### Scenario 1: Compensation Analysis & Reporting

**Business Problem**: HR wants to identify salary inequality within departments.

**Solution Steps**:
1. **Stage 1**: Filter active employees into a temp table
2. **Stage 2**: Compute departmental salary statistics (avg, median, range, stddev)
3. **Stage 3**: Identify salary outliers by comparing individuals to their department average
4. **Stage 4**: Compute retention risk scores based on tenure and underpayment

**Key Techniques**:
- `PERCENTILE_CONT()` for median calculations
- `STDDEV_POP()` for measuring salary variance
- `CASE` statements for flagging conditions
- Multi-stage table joins

**Expected Output**:
- Salary statistics by department
- High/low compensation outliers
- Retention risk candidates for HR review

---

### Scenario 2: Data Quality Validation & ETL Staging

**Business Problem**: A vendor sends product updates with dirty data (extra spaces, currency symbols, invalid formats).

**Solution Steps**:
1. **Raw Feed**: Create temp table with unvalidated vendor data
2. **Validation**: Apply regex patterns to validate format and type
3. **Cleaning**: Remove formatting noise, cast to proper types
4. **Status Flagging**: Mark records as VALID or INVALID with error reasons

**Key Techniques**:
- Regular expressions: `~` operator for pattern matching
- `TRIM()` for whitespace removal
- `CAST()` for type conversion with error handling
- `CASE` statements for status and error messages

**Expected Output**:
- Validated records ready for production insertion
- Invalid records flagged for data team review
- Clear error messages explaining why records failed validation

**Safety Benefit**:
Without this staging layer, corrupt data could be inserted directly into the products table, requiring rollback and manual cleanup.

---

### Scenario 3: Analytical Warehouse - Sales Performance

**Business Problem**: Build a sales dashboard with multiple views of order/employee/product/location data.

**Solution Steps**:
1. **Base Fact Table**: Denormalize orders, order_lines, products, and employees
2. **Employee Performance**: Aggregate sales by salesperson
3. **Product Performance**: Compute revenue by product and category
4. **Geographic Performance**: Show sales metrics by location
5. **Executive Summary**: Roll up to high-level KPIs

**Key Techniques**:
- Joining multiple tables with normalization
- Date extraction (`EXTRACT()`)
- Multiple aggregation levels
- `LEFT JOIN` to preserve products with no orders

**Expected Output**:
- Employee sales rankings
- Top products and categories
- Regional performance metrics
- KPI dashboard for executive review

---

## Why Use Temp Tables?

| Aspect | Temp Tables | Directly Modifying Production |
|--------|------------|------|
| **Safety** | No risk to live data | Requires careful rollback procedures |
| **Readability** | Named intermediate results | Deep nesting or complex CTEs |
| **Debugging** | Easy to `SELECT` from each stage | Harder to isolate which step failed |
| **Performance** | Can index; reusable across queries | May recalculate identical subqueries |
| **Auditability** | Clear step-by-step transformation | Implicit logic buried in queries |
| **Team Collaboration** | Intermediate results visible to all | Requires reading entire query |

---

## Exercise Structure

Each scenario includes:

1. **Comments explaining the business problem**
2. **Step-by-step temp table creation**
3. **Verification queries** to check results at each stage
4. **Final analysis queries** showing the output
5. **Comparison queries** showing temp table advantages

## Running the Exercise

### Option 1: Run the entire script
```bash
psql -U postgres -d cmap1815 -f temp_tables_exercise.sql
```

### Option 2: Run in VS Code with SQLTools
1. Open `temp_tables_exercise.sql`
2. Select all queries (`Ctrl+A` / `Cmd+A`)
3. Execute with "Run Query" button or `Ctrl+E, Ctrl+E`

### Option 3: Run by scenario
You can comment out Scenarios 2 and 3, run Scenario 1 to completion, then comment/uncomment as needed.

## Practice Questions

### Scenario 1 Questions
1. Which department has the highest salary variance?
2. Identify 2-3 employees flagged as retention risks. What compensation issue do they share?
3. What is the median salary in each department?

### Scenario 2 Questions
1. How many vendor records failed validation?
2. What data quality issues were found?
3. What percentage of vendor feed records are production-ready?
4. How would you modify the validation logic to allow partial refunds (e.g., `-$10.00`)?

### Scenario 3 Questions
1. Who is the top-performing salesperson?
2. Which product category generates the most revenue?
3. Which location has the strongest performance?
4. What is the average order value across all transactions?
5. How would you add a "year-over-year growth" metric?

---

## Common Temp Table Patterns

### Pattern 1: Progressive Refinement
```sql
-- Raw data with all records
CREATE TEMP TABLE stage_1_raw AS SELECT * FROM source;

-- Filtered to records meeting criteria
CREATE TEMP TABLE stage_2_filtered AS 
  SELECT * FROM stage_1_raw WHERE meets_criteria = TRUE;

-- Aggregated/transformed
CREATE TEMP TABLE stage_3_aggregated AS 
  SELECT category, COUNT(*), SUM(amount) FROM stage_2_filtered 
  GROUP BY category;
```

### Pattern 2: Denormalization for Analysis
```sql
-- Flatten normalized tables into single analytical view
CREATE TEMP TABLE fact_table AS
  SELECT 
    o.order_id,
    o.order_date,
    e.employee_name,
    p.product_name,
    ol.quantity * ol.unit_price AS line_total
  FROM orders o
  JOIN order_lines ol ON ...
  JOIN products p ON ...
  JOIN employees e ON ...;
```

### Pattern 3: Data Validation
```sql
-- Apply validation rules and flag issues
CREATE TEMP TABLE validated_data AS
  SELECT 
    raw_field,
    CASE WHEN raw_field ~ '^[0-9]{3}-[0-9]{2}-[0-9]{4}$' 
      THEN 'VALID' ELSE 'INVALID' END AS validation_status
  FROM raw_import;
```

### Pattern 4: Metrics Computation
```sql
-- Compute multiple levels of aggregation
CREATE TEMP TABLE dept_metrics AS
  SELECT 
    department,
    COUNT(*) AS emp_count,
    AVG(salary) AS avg_salary,
    MAX(salary) AS max_salary,
    STDDEV_POP(salary) AS salary_stddev
  FROM employees
  GROUP BY department;
```

---

## Extension Ideas

Try these modifications to deepen your understanding:

1. **Scenario 1 Extension**: Add a "peer comparison" column showing how each employee's salary compares to the department median.

2. **Scenario 2 Extension**: Add logic to detect duplicate products by name and suggest merging.

3. **Scenario 3 Extension**: Create a "salesperson ranking" temp table that ranks employees by multiple KPIs (revenue, order count, avg order value).

4. **Cross-Scenario**: Combine data from all three scenarios - show which top salespeople have compensation issues (retention risk).

---

## Best Practices

✅ **DO**:
- Use descriptive names: `temp_cleaned_vendor_feed` not `t1`
- Add comments explaining each stage
- Test validation logic with intentionally bad data
- Keep staging tables focused on one transformation
- Check row counts at each stage

❌ **DON'T**:
- Try to do too much in one temp table
- Forget to validate data before production insertion
- Use temp tables when a simple CTE would suffice
- Assume temp table data persists after session ends
- Mix multiple transformations without intermediate verification steps

---

## Related SQL Concepts

- **CTEs (Common Table Expressions)**: Similar to temp tables but don't persist. Use for single-query complexity.
- **Views**: Persistent versions of temp table logic. Use when multiple users need the same analytical view.
- **Materialized Views**: Views that store computed results for performance. Use for expensive computations accessed frequently.
- **Transactions**: Combine with temp tables to test changes without permanent modifications.

---

## Reference

- [PostgreSQL: CREATE TEMPORARY TABLE](https://www.postgresql.org/docs/current/sql-createtable.html)
- [PostgreSQL: Pattern Matching](https://www.postgresql.org/docs/current/functions-matching.html)
- [PostgreSQL: Aggregate Functions](https://www.postgresql.org/docs/current/functions-aggregate.html)
- [PostgreSQL: String Functions](https://www.postgresql.org/docs/current/functions-string.html)
