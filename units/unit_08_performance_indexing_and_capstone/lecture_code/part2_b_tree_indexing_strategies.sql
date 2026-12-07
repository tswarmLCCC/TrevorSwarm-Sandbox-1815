-- ============================================================================
-- CMAP 1815: Introduction to Modern SQL
-- Unit 8: Query Performance, Indexing & Capstone Defense
-- Script 2: B-Tree Indexing Strategies & The Write Penalty
-- For a larger before-and-after demonstration, see part4_large_table_index_demo.sql.
-- ============================================================================

-- ----------------------------------------------------------------------------
-- TEACHING CARD 1: Single-Column B-Tree Indexing
-- The planner may use an index for selective queries on larger tables.
-- ----------------------------------------------------------------------------

-- Before indexing: Profile search by department
EXPLAIN ANALYZE
SELECT employee_id, first_name, last_name, salary
FROM employees
WHERE department = 'Research';

-- Create B-Tree Index
CREATE INDEX IF NOT EXISTS idx_employees_dept ON employees(department);

-- After indexing: Re-profile; the planner may still prefer a sequential scan
-- on a small table or when many rows match.
EXPLAIN ANALYZE
SELECT employee_id, first_name, last_name, salary
FROM employees
WHERE department = 'Research';

-- ----------------------------------------------------------------------------
-- TEACHING CARD 2: Composite (Multi-Column) Indexing
-- Optimizing queries that filter on multiple columns simultaneously.
-- Rule: The index is most effective when queries filter on the leading column!
-- ----------------------------------------------------------------------------

CREATE INDEX IF NOT EXISTS idx_employees_dept_salary ON employees(department, salary);

-- Query utilizing both leading and secondary index keys
EXPLAIN ANALYZE
SELECT employee_id, first_name, last_name, salary
FROM employees
WHERE department = 'Research' AND salary > 75000.00;

-- ----------------------------------------------------------------------------
-- TEACHING CARD 3: Partial Indexing (Storage & Write Optimization)
-- Index only the subset of rows that queries actually filter on.
-- ----------------------------------------------------------------------------

-- Index only active employees to keep this index smaller than a full-table index:
CREATE INDEX IF NOT EXISTS idx_employees_active_salaries 
ON employees(salary) 
WHERE is_active = TRUE;

-- ----------------------------------------------------------------------------
-- TEACHING CARD 4: Inspecting Index Usage & Catalog Metadata
-- ----------------------------------------------------------------------------

SELECT 
    schemaname,
    relname AS table_name,
    indexrelname AS index_name,
    idx_scan AS number_of_scans,
    idx_tup_read AS tuples_read,
    idx_tup_fetch AS tuples_fetched
FROM pg_stat_user_indexes
WHERE relname IN ('employees', 'products', 'orders');
