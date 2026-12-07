

Page
4
of 4
-- Part 1: Two-Table INNER JOINs & Disambiguation (25 Points)
-- 1. Staff Regional Roster:** Join `employees` and `locations`. Retrieve the
employee's `first_name`, `last_name`, `title`, and the `city` and `state` of their
assigned location. Sort by `state` ascending, then by `last_name` ascending.
SELECT
e.first_name,
e.last_name,
e.title,
l.city,
l.state
FROM employees e
JOIN locations l
ON e.location_id = l.location_id
ORDER BY
l.state ASC,
e.last_name ASC;
-- 2. Headquarters Staff Directory:** Modify Challenge 1 to display only employees
assigned to facilities in the state of `'WY'`. Project `full_name` (combined),
`department`, `city`, and `facility_type`.
SELECT
e.first_name || ' ' || e.last_name AS full_name,
e.department,
l.city,
l.facility_type
FROM employees e
JOIN locations l
ON e.location_id = l.location_id
WHERE l.state = 'WY';
-- 3. Order Ownership Audit:** Join `orders` and `employees`. Retrieve `order_id`,
`order_date`, `status`, and the full name of the employee who processed the order
(`first_name || ' ' || last_name AS processed_by`). Sort by `order_date`
descending.
SELECT
o.order_id,
o.order_date,
o.status,
e.first_name || ' ' || e.last_name AS processed_by
FROM orders o
JOIN employees e
ON o.employee_id = e.employee_id
ORDER BY
o.order_date DESC;
---
-- Part 2: Multi-Table Transaction Reconstructions (30 Points)
-- 4. Order Line Subtotals (3 Tables):
-- Join `orders`, `order_lines`, and `products`. Display:
-- `o.order_id`
-- `o.order_date`
-- `p.product_name`
-- `p.category`
-- `ol.quantity`
-- `ol.unit_price`
-- A calculated column `line_subtotal` (`ol.quantity * ol.unit_price`)
-- Sort by `order_id` ascending, then by `line_subtotal` descending.
SELECT
o.order_id,
o.order_date,
p.product_name,
p.category,
ol.quantity,
ol.unit_price,
(ol.quantity * ol.unit_price) AS line_subtotal
FROM orders o
JOIN order_lines ol
ON o.order_id = ol.order_id
JOIN products p
on ol.product_id = p.product_id
ORDER BY
o.order_id ASC,
line_subtotal DESC;
-- 5. High-Value Item Sales:
-- Using the 3-table join from Challenge 4, filter for individual line items where
the `line_subtotal` is strictly greater than `$150.00`. Order from highest subtotal
to lowest.
SELECT
o.order_id,
o.order_date,
p.product_name,
p.category,
ol.quantity,
ol.unit_price,
(ol.quantity * ol.unit_price) AS line_subtotal
FROM orders o
JOIN order_lines AS ol
ON o.order_id = ol.order_id
JOIN products p
ON ol.product_id = p.product_id
WHERE (ol.quantity * ol.unit_price) > 150.00
ORDER BY
line_subtotal DESC;
-- 6. Full Operational Audit Trail (4 Tables):
-- Trace transactions from the sales rep's physical office all the way to the line
item. Join `locations` $\rightarrow$ `employees` $\rightarrow$ `orders` $
\rightarrow$ `order_lines`. Display:
-- `o.order_id`
-- `l.city AS sales_office_city`
-- `e.last_name AS employee_last_name`
-- `ol.quantity`
-- `ol.unit_price`
-- Filter for orders with `status = 'Completed'`. Sort by `order_id` ascending.
SELECT
o.order_id,
l.city AS sales_office_city,
e.last_name AS employee_last_name,
ol.quantity,
ol.unit_price
FROM locations l
JOIN employees e
ON l.location_id = e.location_id
JOIN orders o
ON e.employee_id = o.employee_id
JOIN order_lines ol
ON o.order_id = ol.order_id
WHERE o.status = 'Completed'
ORDER BY
o.order_id ASC;
---
-- Part 3: Outer Joins & Data Loss Prevention (25 Points)
-- 7. Complete Inventory Visibility:
-- Write a query that lists **ALL products** in the database alongside any order
line items, using a `LEFT JOIN` from `products` to `order_lines`. Display
`p.product_id`, `p.product_name`, `p.stock_quantity`, `ol.order_id`, and
`ol.quantity`. Notice the `NULL` values for products that have never been
purchased!
SELECT
p.product_id,
p.product_name,
p.stock_quantity,
ol.order_id,
ol.quantity
FROM products p
LEFT JOIN order_lines ol
ON p.product_id = ol.product_id;
-- 8. Locations Staffing Overview:
-- Write a query using a `LEFT JOIN` from `locations` to `employees` that shows
every facility in the company and any employees assigned to it. Display `l.city`,
`l.facility_type`, `e.first_name`, and `e.last_name`. Sort by `l.city` ascending.
SELECT
l.city,
l.facility_type,
e.first_name,
e.last_name
FROM locations l
LEFT JOIN employees e
ON l.location_id = e.location_id
ORDER BY
l.city ASC;
---
-- Part 4: Anomaly Audits via Anti-Joins (20 Points)
--9. Dead Inventory Detection (The Anti-Join):
-- Write an Anti-Join query to find all products that have **NEVER appeared in any
customer order**. Display `p.product_id`, `p.sku`, `p.product_name`,
`p.stock_quantity`, and `p.retail_price`. Order by `stock_quantity` descending to
highlight tied-up warehouse capital.
SELECT
p.product_id,
p.sku,
p.product_name,
p.stock_quantity,
p.retail_price
FROM products p
LEFT JOIN order_lines ol
ON p.product_id = ol.product_id
WHERE ol.product_id IS NULL
ORDER BY
p.stock_quantity DESC;
--10. Unstaffed Facility Audit:
-- Write an Anti-Join query against `locations` and `employees` to find facilities
that currently have **zero employees assigned**. Display `l.location_id`, `l.city`,
`l.state`, and `l.facility_type`.
SELECT
l.location_id,
l.city,
l.state,
l.facility_type
FROM locations l
LEFT JOIN employees e
ON l.location_id = e.location_id
WHERE e.employee_id IS NULL;
