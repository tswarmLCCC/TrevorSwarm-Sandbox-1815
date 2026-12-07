# Temporary Tables - Lecture Companion

## Quick Overview (2 minutes)

**What are temp tables?**
- Tables that exist only for your current database session
- Automatically deleted when you disconnect
- Perfect for safe data exploration and multi-step analysis

**Why use them?**
- ✅ Don't touch production data
- ✅ Make complex queries readable
- ✅ Build analysis step-by-step
- ✅ Easy to debug

---

## Example 1: Simple Staging (5 minutes)

### The Scenario
You want to analyze just Operations employees' compensation.

### Without Temp Tables (messy)
```sql
SELECT e1.name, e1.salary, e1.tenure,
       ROUND((SELECT AVG(salary) FROM employees e2 
              WHERE e2.department = 'Operations' AND e2.is_active) -
             e1.salary, 2) AS vs_avg
FROM employees e1
WHERE e1.department = 'Operations' AND e1.is_active;
```
❌ Nested, hard to read, recalculates average multiple times

### With Temp Tables (clean)
```sql
CREATE TEMP TABLE temp_ops_employees AS
  SELECT employee_id, name, salary, tenure
  FROM employees
  WHERE department = 'Operations' AND is_active;

SELECT name, salary, tenure,
       ROUND(AVG(salary) OVER (), 2) AS dept_avg,
       ROUND(salary - AVG(salary) OVER (), 2) AS vs_avg
FROM temp_ops_employees;
```
✅ Clear intent, easy to debug, reusable

---

## Example 2: Data Validation (5 minutes)

### The Scenario
Vendor sends product data with messy formatting. Can't trust it for production.

### The Problem Data
```
sku         | product_name       | price_str  | qty_str
------------|-------------------|------------|--------
PROD-001    | "  Wireless Mouse" | " $45.99 " | " 120 "
PROD-ERR    | "Bad Product"      | "INVALID"  | "ABC"
```

### The Solution: Validate Before Production
```sql
CREATE TEMP TABLE temp_vendor_clean AS
  SELECT 
    sku,
    TRIM(product_name) AS product_name,
    CAST(TRIM(BOTH ' $' FROM price_str) AS NUMERIC) AS price,
    CASE WHEN price_str ~ '^\s*\$?[0-9]+(\.[0-9]{2})?\s*$' 
         THEN 'VALID' ELSE 'INVALID' END AS status
  FROM temp_vendor_import;

-- Only insert the valid records
INSERT INTO products (...)
SELECT * FROM temp_vendor_clean 
WHERE status = 'VALID';
```

### Key Points
- Regex pattern: `~ '^\s*\$?[0-9]+(\.[0-9]{2})?\s*$'` = valid price
- TRIM() removes spaces before/after
- Bad data flagged but not deleted (audit trail)
- Production stays clean

---

## Example 3: Multi-Stage Analysis (7 minutes)

### The Scenario
Find employees at risk of leaving: high tenure + below-average pay

### Stage 1: Department Averages
```sql
CREATE TEMP TABLE temp_dept_avg AS
  SELECT department, AVG(salary) AS avg_sal
  FROM employees WHERE department IS NOT NULL
  GROUP BY department;
```
What it does: Compute one number per department

### Stage 2: Individual Comparisons
```sql
CREATE TEMP TABLE temp_salary_analysis AS
  SELECT e.name, e.department, e.salary, d.avg_sal,
         salary - d.avg_sal AS salary_gap,
         tenure
  FROM employees e
  JOIN temp_dept_avg d ON e.department = d.department;
```
What it does: Compare each person to their department average

### Stage 3: Risk Scoring
```sql
CREATE TEMP TABLE temp_retention_risk AS
  SELECT name, department, tenure, salary_gap,
         (tenure * 5) + 
         CASE WHEN salary_gap < -10000 THEN 50 ELSE 0 END 
         AS risk_score
  FROM temp_salary_analysis
  WHERE salary_gap < 0;
```
What it does: Score the flight risk (high tenure + underpaid)

### Why This Works
- **Stage 1** is independent (just averages)
- **Stage 2** depends on Stage 1 (joins to it)
- **Stage 3** depends on Stage 2 (references it)
- Each stage can be tested separately
- Easy to find errors at each level

---

## Comparison: Before & After Using Temp Tables

### ❌ Without Temp Tables
```
Complex Nested Query (200 lines)
    ↓
Hard to read
    ↓
Subqueries calculated multiple times
    ↓
Bug? Where?
    ↓
Full query rewrite needed
```

### ✅ With Temp Tables
```
Stage 1: temp_avg_salary (10 lines) ← Test
    ↓
Stage 2: temp_salary_analysis (10 lines) ← Test
    ↓
Stage 3: temp_risk_scores (10 lines) ← Test
    ↓
Easy to read
    ↓
Each stage verified independently
    ↓
Bug? Check each stage separately
```

---

## Live Demo Script (for instructor)

1. **Show Example 1** (~2 min)
   - Run the temp table creation
   - Show `SELECT * FROM temp_ops_employees` 
   - Show the final analysis query
   - Point out: "Much easier to read than nested version"

2. **Show Example 2** (~3 min)
   - Show the raw dirty data
   - Run the validation query
   - Show valid records: 2 of 3 passed
   - Show invalid records: caught before production
   - **Key point**: "This prevents corrupt data from harming production"

3. **Show Example 3** (~5 min)
   - Run Stage 1, show dept averages
   - Run Stage 2, show individual comparisons
   - Run Stage 3, show final risk scores
   - Ask: "Who is most at risk? Why?" → Lily Shen (10 years, $26K underpaid)
   - **Key point**: "Built complexity step-by-step, easy to follow logic"

4. **Wrap Up** (~2 min)
   - When to use: Complex analysis, data validation, multi-step ETL
   - When NOT to use: Simple one-off queries (use CTE instead)
   - Memory consideration: Cleared at session end (good for dev)

---

## Key SQL Patterns for Temp Tables

### Pattern 1: Filter & Aggregate
```sql
CREATE TEMP TABLE temp_subset AS
  SELECT * FROM source_table WHERE criteria;
-- Then analyze just what you need
```

### Pattern 2: Validate & Clean
```sql
CREATE TEMP TABLE temp_clean AS
  SELECT 
    TRIM(col1) AS col1,
    CAST(col2 AS NUMERIC) AS col2,
    CASE WHEN col2 ~ '^[0-9]+$' THEN 'VALID' ELSE 'INVALID' END AS status
  FROM temp_raw;
```

### Pattern 3: Join & Denormalize
```sql
CREATE TEMP TABLE temp_fact AS
  SELECT a.id, a.name, b.amount, c.category
  FROM table_a a
  JOIN table_b b ON a.id = b.a_id
  JOIN table_c c ON b.id = c.b_id;
```

### Pattern 4: Aggregate in Stages
```sql
-- Stage 1: By category
CREATE TEMP TABLE temp_by_category AS
  SELECT category, SUM(amount) FROM source GROUP BY category;

-- Stage 2: By region  
CREATE TEMP TABLE temp_by_region AS
  SELECT region, SUM(amount) FROM source GROUP BY region;

-- Stage 3: Combine insights
SELECT * FROM temp_by_category JOIN temp_by_region;
```

---

## Common Questions Students Ask

**Q: Do temp tables slow down queries?**
A: No - they're actually faster because PostgreSQL keeps them in memory and can optimize them.

**Q: What happens if I disconnect?**
A: Temp table is automatically dropped. This is a feature for session isolation.

**Q: Can I make a temp table permanent?**
A: Yes! Use `CREATE TABLE` instead of `CREATE TEMP TABLE`. But be careful!

**Q: How big can a temp table be?**
A: Limited by available RAM on your server. Great for analysis, not for massive data loads.

**Q: Why not just use WHERE clauses instead of temp tables?**
A: Good question! For simple filters, you're right. But temp tables shine when:
- Multiple queries need the same subset
- Building complex multi-stage logic
- Validating data before production insertion

---

## Glossary

| Term | Meaning |
|------|---------|
| **Denormalize** | Combine data from multiple tables into one for analysis |
| **Stage** | One step in a multi-step process |
| **Validation** | Checking data is in correct format/range |
| **Regex** | Pattern matching language (e.g., `~ '^\$[0-9]+\.[0-9]{2}$'`) |
| **Aggregate** | Combine multiple rows into summary (SUM, COUNT, AVG) |
| **Flight risk** | Employee likely to leave company |
| **Production** | Live database that customers use (treat carefully!) |

---

## Files in This Package

1. **temp_tables_lecture.sql** (5.6 KB)
   - Code for live demo
   - 3 examples, ~50 lines each
   - Ready to run in psql

2. **TEMP_TABLES_GUIDE.md**
   - Full guide with 3 detailed scenarios
   - Best for post-lecture reading

3. **TEMP_TABLES_QUICK_REFERENCE.md**
   - Cheat sheet with all patterns
   - Good for student handout

4. **TEMP_TABLES_SOLUTIONS.sql**
   - Answer key for practice questions
   - For after lecture

---

## Follow-Up Assignment Ideas

**Easy (if you have 15 minutes):**
- Modify Example 1 to also show highest earner in each dept
- Change Example 2 regex to accept negative prices (refunds)

**Medium (homework):**
- Create temp table of top 3 products by revenue
- Build retention risk scoring for all departments

**Hard (group project):**
- Build complete ETL pipeline: raw data → cleaned → production
- Add duplicate detection logic
- Create dashboard combining multiple analyses

---

## Thought Questions for Discussion

1. "Why is Example 2 safer than directly inserting vendor data?"
2. "If temp tables get deleted at session end, what happens in production?"
3. "When would you use a temp table vs. a regular table vs. a CTE?"
4. "How would you modify Example 3 to also track promotion candidates?"
5. "What regex pattern would validate an email address?"

