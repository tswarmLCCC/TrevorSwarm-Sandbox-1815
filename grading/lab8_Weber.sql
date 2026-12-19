--- Part 1: Schema Architecture & Declarative Integrity (3NF)
-- Design and construct an enterprise logistics management schema consisting of three normalized entities:
-- 1. `logistics_hubs`: `hub_id SERIAL PRIMARY KEY`, `hub_name VARCHAR(100) NOT NULL`, `region VARCHAR(50) NOT NULL`, `is_active BOOLEAN NOT NULL DEFAULT TRUE`.
-- 2. `freight_shipments`: `shipment_id SERIAL PRIMARY KEY`, `hub_id INT NOT NULL REFERENCES logistics_hubs(hub_id) ON DELETE RESTRICT`, `tracking_code VARCHAR(50) NOT NULL UNIQUE`, `declared_value NUMERIC(10,2) NOT NULL CHECK (declared_value >= 0.00)`, `status VARCHAR(20) NOT NULL CHECK (status IN ('Pending', 'In Transit', 'Delivered', 'Cancelled'))`, `shipped_date DATE DEFAULT CURRENT_DATE`.
-- 3. `shipment_audit_log`: `audit_id SERIAL PRIMARY KEY`, `shipment_id INT NOT NULL`, `old_status VARCHAR(20)`, `new_status VARCHAR(20)`, `modified_by VARCHAR(50) DEFAULT CURRENT_USER`, `modified_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP`.

-- 1. logistics_hubs
CREATE TABLE logistics_hubs (
    hub_id SERIAL PRIMARY KEY,
    hub_name VARCHAR(100) NOT NULL,
    region VARCHAR(50) NOT NULL,
    is_active BOOLEAN NOT NULL DEFAULT TRUE
);

-- 2. freight_shipments
CREATE TABLE frieght_shipments (
    shipment_id SERIAL PRIMARY KEY,
    hub_id INT NOT NULL
        REFERENCES logistics_hubs (hub_id) ON DELETE RESTRICT,
    tracking_code VARCHAR(50) NOT NULL UNIQUE,
    declared_value NUMERIC(10,2) NOT NULL
        CHECK (declared_value >= 0.00),
    status VARCHAR(20) NOT NULL
        CHECK (status IN ('Pending', 'In Transit', 'Delivered', 'Cancelled')),
    shipped_date DATE DEFAULT CURRENT_DATE
);

-- 3. shipment_audit_log
CREATE TABLE shipment_audit_log (
    audit_id SERIAL PRIMARY KEY,
    shipment_id INT NOT NULL,
    old_status VARCHAR(20),
    new_status VARCHAR(20),
    modified_by VARCHAR(50) DEFAULT CURRENT_USER,
    modified_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);



--- Part 2: Safe Ingestion Pipeline via Temporary Staging Table
-- Simulate importing dirty vendor batch records:
-- 1. Create a `CREATE TEMPORARY TABLE stage_vendor_freight` with string-based columns.
-- 2. Ingest 3 raw rows containing unformatted tracking codes and dollar signs.
-- 3. Write a cleaning transformation query that strips whitespace and currency symbols.
-- 4. Promote the clean rows into `freight_shipments` inside an atomic transaction block (`BEGIN ... COMMIT`) using `RETURNING`.

CREATE TEMPORARY TABLE stage_vendor_freight (
    hud_id TEXT,
    tracking_code TEXT,
    declared_value TEXT,
    status TEXT,
    shipped_date TEXT
);

INSERT INTO stage_vendor_freight
    (hub_id, tracking_code, declared_value, status, shipped_date)
VALUES
    ('1', ' TRK-1001 ', '$1,250.50', 'Pending', '2026-12-01'),
    ('1', ' TRK-1002 ', '$2,500.00', 'In Transit', '2026-12-02'),
    ('2', ' TRK-1003 ', '$750.25', 'Delivered', '2026-12-03');

SELECT
    TRIM(hub_id)::INT AS hub_id,
    TRIM(tracking_code) AS tracking_code,
    REPLACE(
        REPLACE(TRIM(declared_value), '$', ''),
        ',', ''
    )::NUMERIC(10,2) AS declared_value,
    TRIM(status) AS status,
    TRIM(shipped_date)::DATE AS shipped_date
FROM stage_vendor_freight;



BEGIN;

INSERT INTO freight_shipments (
    hub_id,
    tracking_code,
    declared_value,
    status,
    shipped_date
) 
SELECT
    TRIM(hub_id)::INT,
    TRIM(tracking_code),
    REPLACE(
        REPLACE(TRIM(declared_value), '$', ''),
        ',', ''
    )::NUMERIC(10,2),
    TRIM(status),
    TRIM(shipped_date)::DATE
FROM stage_vendor_freight

RETURNING
    shipment_id,
    hub_id,
    tracking_code,
    declared_value,
    status,
    shipped_date;

COMMIT;




--- Part 3: Advanced Analytical Intelligence (CTEs & Windows)
-- The Chief Logistics Officer needs an analytical performance report:
-- 1. Write a query utilizing a CTE named `regional_shipment_metrics`.
-- 2. Calculate each hub's `total_shipments` and `total_declared_value`.
-- 3. In the outer query, calculate:
   -- `regional_rank`: Rank hubs within their region by `total_declared_value` descending using `DENSE_RANK()`.
   -- `region_avg_value`: Regional average declared value using `AVG(...) OVER(PARTITION BY region)`.
   -- `variance_from_reg_avg`: Hub's value minus `region_avg_value`.
-- 4. Order by `region`, `regional_rank`.

WITH regional_shipment_metrics AS (
    SELECT
        h.hub_id,
        h.hub_name,
        h.region,
        COUNT(s.shipment_id) AS total_shipments,
        COALESCE(SUM(s.declared_value), 0) AS total_declared_value
    FROM logistics_hubs h
    LEFT JOIN freight_shipments s
        ON h.hub_id = s.hub_id
    GROUP BY
        h.hub_id,
        h.hub_name,
        h.region
)

SELECT
    hub_id,
    hub_name,
    region,
    total_shipments,
    total_declared_value,
    DENSE_RANK() OVER (
        PARTITION BY region
        ORDER BY total_declared_value DESC
    ) AS regional_rank,
    AVG(total_declared_value) OVER (
        PARTITION BY region
    ) AS region_avg_value,
    total_declared_value -
    AVG(total_declared_value) OVER (
        PARTITION BY region
    ) AS variance_from_reg_avg
FROM regional_shipment_metrics
ORDER BY
    region,
    regional_rank;



--- Part 4: Performance Profiling & B-Tree Index Engineering
-- Demonstrate your ability to profile and optimize database performance:
-- 1. Write an `EXPLAIN ANALYZE` query searching for shipments in `freight_shipments` by `status` and `shipped_date`.
-- 2. Inspect the scan type and latency.
-- 3. Construct a targeted composite B-Tree index:
   ```sql
   CREATE INDEX idx_shipments_status_date ON freight_shipments(status, shipped_date);
   ```
-- 4. Re-run `EXPLAIN ANALYZE` and document the performance improvement in a SQL comment block.
-- 5. In a 2-sentence comment, explain the Write Penalty and identify when this index should be dropped.
EXPLAIN ANALYZE
SELECT shipment_id, tracking_code, declared_value
FROM freight_shipments
WHERE status = 'Delivered'
  AND shipped_date BETWEEN DATE '2026-01-01' AND DATE '2026-12-31';

CREATE INDEX idx_shipments_status_date
ON freight_shipments(status, shipped_date);

EXPLAIN ANALYZE
SELECT shipment_id, tracking_code, declared_value
FROM freight_shipments
WHERE status = 'Delivered'
  AND shipped_date BETWEEN DATE '2026-01-01' AND DATE '2026-12-31';

-- The Write Penalty is the extra work every INSERT, UPDATE of status or shipped_date, 
-- and DELETE must do to keep this index synchronized with the table, which slows writes 
-- and uses extra disk space. Drop the index if pg_stat_user_indexes shows a very low idx_scan count 
-- over a representative period, or if write-heavy workloads outweigh the read benefit




--- Part 5: Transactional Audit Event Capture
-- Execute a status update changing a shipment from `'In Transit'` to `'Delivered'`:
-- Wrap the update and a companion insert into `shipment_audit_log` inside an atomic transaction (`BEGIN ... COMMIT`).
-- Query `shipment_audit_log` to display the verified audit trail.

BEGIN;

WITH updated_shipment AS (
    UPDATE freight_shipments
    SET status = 'Delivered'
    WHERE shipment_id = 1
      AND status = 'In Transit'
    RETURNING shipment_id, 'In Transit' AS old_status, status AS new_status
)
INSERT INTO shipment_audit_log (
    shipment_id,
    old_status,
    new_status,
    modified_by,
    modified_at
)
SELECT
    shipment_id,
    old_status,
    new_status,
    CURRENT_USER,
    CURRENT_TIMESTAMP
FROM updated_shipment;

COMMIT;


SELECT
    audit_id,
    shipment_id,
    old_status,
    new_status,
    modified_by,
    modified_at
FROM shipment_audit_log
WHERE shipment_id = 1
ORDER BY modified_at DESC;
