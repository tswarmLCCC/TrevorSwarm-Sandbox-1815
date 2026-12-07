-- ============================================================================
-- CMAP 1815: Introduction to Modern SQL
-- Unit 8: Performance, Indexing & Capstone Defense
-- Script 4: Measuring an Index on a Larger Table
-- ============================================================================

-- Run this entire script in one PostgreSQL session. It creates one million
-- synthetic employees in a temporary table; no course tables are changed.
-- Creating the data and index takes time and temporary disk space. The table
-- is removed at the end or automatically when the session disconnects.

DROP TABLE IF EXISTS pg_temp.index_demo_employees;

CREATE TEMP TABLE index_demo_employees AS
SELECT
    n AS employee_id,
    'Employee ' || n AS employee_name,
    CASE WHEN n % 10000 = 0 THEN 'Research' ELSE 'Operations' END AS department,
    50000 + (n % 100000) AS salary
FROM generate_series(1, 1000000) AS series(n);

-- Temporary tables need manual statistics for accurate planner estimates.
ANALYZE index_demo_employees;

-- 100 of the 1,000,000 employees are in Research.
-- Before the index, PostgreSQL must scan the table to find them.
EXPLAIN (ANALYZE, BUFFERS)
SELECT employee_id, employee_name, salary
FROM index_demo_employees
WHERE department = 'Research';

-- Build a B-tree index on the column used in the filter.
CREATE INDEX idx_demo_employees_department
ON index_demo_employees(department);

ANALYZE index_demo_employees;

-- Run the exact same query and compare scan type, actual rows, execution
-- time, and buffers. Depending on the planner, this may be an Index Scan or
-- a Bitmap Index Scan followed by a Bitmap Heap Scan.
EXPLAIN (ANALYZE, BUFFERS)
SELECT employee_id, employee_name, salary
FROM index_demo_employees
WHERE department = 'Research';

-- Timings vary with hardware, caching, and other activity. The first run may
-- warm the cache, so repeat the experiment to compare results. An index also
-- costs space and makes writes more expensive; it is not always faster for
-- queries that return a large portion of a table.
DROP TABLE pg_temp.index_demo_employees;
