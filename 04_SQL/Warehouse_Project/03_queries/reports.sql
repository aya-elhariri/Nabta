-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 03_queries/reports.sql
-- Description : Analytical Views & SQL Queries covering FR-47 to FR-56
-- ============================================================================

SET DEFINE OFF;

-- ============================================================================
-- 1. INVENTORY BY WAREHOUSE VIEW (FR-47)
-- ============================================================================
CREATE OR REPLACE VIEW VW_INVENTORY_BY_WAREHOUSE AS
SELECT
    w.warehouse_code,
    w.warehouse_name,
    wz.zone_code,
    wz.zone_name,
    sl.location_code,
    p.sku,
    p.product_name,
    il.lot_number,
    il.expiry_date,
    ib.quantity_on_hand,
    ib.quantity_reserved,
    ib.quantity_available,
    uom.uom_code AS base_uom
FROM INVENTORY_BALANCES ib
JOIN STORAGE_LOCATIONS sl  ON ib.location_id = sl.location_id
JOIN WAREHOUSE_ZONES wz    ON sl.zone_id = wz.zone_id
JOIN WAREHOUSES w          ON wz.warehouse_id = w.warehouse_id
JOIN PRODUCTS p            ON ib.product_id = p.product_id
JOIN UNITS_OF_MEASURE uom  ON p.base_uom_id = uom.uom_id
LEFT JOIN INVENTORY_LOTS il ON ib.lot_id = il.lot_id;

-- ============================================================================
-- 2. LOW STOCK ALERT REPORT VIEW (FR-48)
-- ============================================================================
CREATE OR REPLACE VIEW VW_LOW_STOCK_REPORT AS
SELECT
    w.warehouse_code,
    w.warehouse_name,
    p.sku,
    p.product_name,
    p.reorder_level,
    p.reorder_quantity,
    NVL(SUM(ib.quantity_available), 0) AS total_available_qty,
    (p.reorder_level - NVL(SUM(ib.quantity_available), 0)) AS shortage_qty
FROM PRODUCTS p
CROSS JOIN WAREHOUSES w
LEFT JOIN WAREHOUSE_ZONES wz    ON wz.warehouse_id = w.warehouse_id
LEFT JOIN STORAGE_LOCATIONS sl  ON sl.zone_id = wz.zone_id
LEFT JOIN INVENTORY_BALANCES ib ON ib.location_id = sl.location_id
                               AND ib.product_id = p.product_id
WHERE p.product_status = 'ACTIVE'
  AND w.warehouse_status = 'ACTIVE'
GROUP BY
    w.warehouse_code,
    w.warehouse_name,
    p.sku,
    p.product_name,
    p.reorder_level,
    p.reorder_quantity
HAVING NVL(SUM(ib.quantity_available), 0) < p.reorder_level;

-- ============================================================================
-- 3. WAREHOUSE UTILIZATION REPORT VIEW (FR-49)
-- ============================================================================
CREATE OR REPLACE VIEW VW_WAREHOUSE_UTILIZATION AS
SELECT
    w.warehouse_code,
    w.warehouse_name,
    wz.zone_code,
    wz.zone_name,
    wz.zone_capacity AS configured_zone_capacity,
    NVL(SUM(ib.quantity_on_hand), 0) AS used_capacity,
    ROUND((NVL(SUM(ib.quantity_on_hand), 0) / NULLIF(wz.zone_capacity, 0)) * 100, 2) AS utilization_pct
FROM WAREHOUSES w
JOIN WAREHOUSE_ZONES wz         ON wz.warehouse_id = w.warehouse_id
LEFT JOIN STORAGE_LOCATIONS sl  ON sl.zone_id = wz.zone_id
LEFT JOIN INVENTORY_BALANCES ib ON ib.location_id = sl.location_id
GROUP BY
    w.warehouse_code,
    w.warehouse_name,
    wz.zone_code,
    wz.zone_name,
    wz.zone_capacity;

-- ============================================================================
-- 4. INBOUND RECEIVING REPORT VIEW (FR-50)
-- ============================================================================
CREATE OR REPLACE VIEW VW_INBOUND_RECEIVING_REPORT AS
SELECT
    po.po_number,
    s.supplier_name,
    w.warehouse_name,
    pol.line_number AS po_line_number,
    p.sku,
    p.product_name,
    pol.ordered_quantity,
    NVL(SUM(grl.received_quantity), 0) AS total_received_quantity,
    (pol.ordered_quantity - NVL(SUM(grl.received_quantity), 0)) AS outstanding_quantity,
    po.po_status
FROM PURCHASE_ORDERS po
JOIN SUPPLIERS s               ON po.supplier_id = s.supplier_id
JOIN WAREHOUSES w              ON po.warehouse_id = w.warehouse_id
JOIN PURCHASE_ORDER_LINES pol  ON po.purchase_order_id = pol.purchase_order_id
JOIN PRODUCTS p                ON pol.product_id = p.product_id
LEFT JOIN GOODS_RECEIPT_LINES grl
    ON pol.purchase_order_id = grl.purchase_order_id
   AND pol.line_number = grl.po_line_number
GROUP BY
    po.po_number,
    s.supplier_name,
    w.warehouse_name,
    pol.line_number,
    p.sku,
    p.product_name,
    pol.ordered_quantity,
    po.po_status;

-- ============================================================================
-- 5. OUTBOUND SHIPMENT & DELAY ANALYSIS VIEW (FR-51 & FR-52)
-- ============================================================================
CREATE OR REPLACE VIEW VW_SHIPMENT_DELAY_ANALYSIS AS
SELECT
    sh.shipment_number,
    sh.tracking_number,
    so.order_number,
    c.customer_name,
    cr.carrier_name,
    dr.route_name,
    sh.shipment_status,
    ds.planned_dispatch_at,
    ds.expected_delivery_at,
    ds.actual_delivery_at,
    CASE
        WHEN ds.actual_delivery_at IS NOT NULL AND ds.actual_delivery_at > ds.expected_delivery_at THEN
            ROUND((CAST(ds.actual_delivery_at AS DATE) - CAST(ds.expected_delivery_at AS DATE)) * 24 * 60, 1)
        ELSE 0
    END AS delay_minutes
FROM SHIPMENTS sh
JOIN SALES_ORDERS so          ON sh.sales_order_id = so.sales_order_id
JOIN CUSTOMERS c              ON so.customer_id = c.customer_id
JOIN CARRIERS cr              ON sh.carrier_id = cr.carrier_id
LEFT JOIN DELIVERY_ROUTES dr  ON sh.route_id = dr.route_id
LEFT JOIN DELIVERY_SCHEDULES ds
    ON sh.shipment_id = ds.shipment_id
   AND ds.revision_number = (
       SELECT MAX(ds2.revision_number)
       FROM DELIVERY_SCHEDULES ds2
       WHERE ds2.shipment_id = sh.shipment_id
   );

-- ============================================================================
-- 6. SLOW-MOVING PRODUCTS REPORT VIEW (FR-53)
-- ============================================================================
CREATE OR REPLACE VIEW VW_SLOW_MOVING_PRODUCTS AS
SELECT
    p.sku,
    p.product_name,
    NVL(SUM(ib.quantity_on_hand), 0) AS current_stock_qty,
    NVL((
        SELECT SUM(ABS(it.quantity_change))
        FROM INVENTORY_TRANSACTIONS it
        WHERE it.product_id = p.product_id
          AND it.transaction_type = 'SHIPMENT'
          AND it.transaction_date >= ADD_MONTHS(CURRENT_TIMESTAMP, -3)
    ), 0) AS outbound_qty_last_90_days
FROM PRODUCTS p
LEFT JOIN INVENTORY_BALANCES ib ON p.product_id = ib.product_id
WHERE p.product_status = 'ACTIVE'
GROUP BY p.product_id, p.sku, p.product_name;

-- ============================================================================
-- 7. INVENTORY TRANSACTION HISTORY VIEW (FR-54)
-- ============================================================================
CREATE OR REPLACE VIEW VW_INVENTORY_TRANSACTION_HISTORY AS
SELECT
    it.transaction_id,
    it.transaction_date,
    it.transaction_type,
    w.warehouse_code,
    sl.location_code,
    p.sku,
    p.product_name,
    il.lot_number,
    it.quantity_change,
    e.first_name || ' ' || e.last_name AS performed_by_name,
    COALESCE(
        gr.receipt_number,
        'ADJ-' || TO_CHAR(it.adjustment_id),
        'TRF-' || TO_CHAR(it.transfer_id),
        sh.shipment_number
    ) AS source_document_ref,
    it.notes
FROM INVENTORY_TRANSACTIONS it
JOIN PRODUCTS p              ON it.product_id = p.product_id
JOIN STORAGE_LOCATIONS sl    ON it.location_id = sl.location_id
JOIN WAREHOUSE_ZONES wz      ON sl.zone_id = wz.zone_id
JOIN WAREHOUSES w            ON wz.warehouse_id = w.warehouse_id
JOIN EMPLOYEES e             ON it.performed_by = e.employee_id
LEFT JOIN INVENTORY_LOTS il  ON it.lot_id = il.lot_id
LEFT JOIN GOODS_RECEIPTS gr  ON it.goods_receipt_id = gr.goods_receipt_id
LEFT JOIN SHIPMENTS sh       ON it.shipment_id = sh.shipment_id;

-- ============================================================================
-- 8. CYCLE COUNT DISCREPANCY REPORT VIEW (FR-55)
-- ============================================================================
CREATE OR REPLACE VIEW VW_CYCLE_COUNT_DISCREPANCIES AS
SELECT
    cc.cycle_count_id,
    cc.count_date,
    w.warehouse_name,
    sl.location_code,
    p.sku,
    p.product_name,
    ccl.expected_quantity,
    ccl.counted_quantity,
    ccl.discrepancy_quantity,
    cc.count_status
FROM CYCLE_COUNTS cc
JOIN WAREHOUSES w            ON cc.warehouse_id = w.warehouse_id
JOIN CYCLE_COUNT_LINES ccl   ON cc.cycle_count_id = ccl.cycle_count_id
JOIN PRODUCTS p              ON ccl.product_id = p.product_id
JOIN STORAGE_LOCATIONS sl    ON ccl.location_id = sl.location_id
WHERE ccl.discrepancy_quantity <> 0;

-- ============================================================================
-- 9. DELIVERY PERFORMANCE REPORT VIEW (FR-56)
-- ============================================================================
CREATE OR REPLACE VIEW VW_DELIVERY_PERFORMANCE AS
SELECT
    cr.carrier_name,
    NVL(dr.route_name, 'Unassigned Route') AS route_name,
    COUNT(DISTINCT sh.shipment_id) AS total_shipments,
    COUNT(DISTINCT CASE WHEN sh.shipment_status = 'DELIVERED' THEN sh.shipment_id END) AS successful_deliveries,
    COUNT(DISTINCT CASE WHEN da.attempt_outcome = 'FAILED' THEN da.attempt_id END) AS failed_attempts,
    COUNT(DISTINCT CASE WHEN ds.actual_delivery_at > ds.expected_delivery_at THEN sh.shipment_id END) AS delayed_shipments
FROM CARRIERS cr
JOIN SHIPMENTS sh               ON cr.carrier_id = sh.carrier_id
LEFT JOIN DELIVERY_ROUTES dr    ON sh.route_id = dr.route_id
LEFT JOIN DELIVERY_ATTEMPTS da  ON sh.shipment_id = da.shipment_id
LEFT JOIN DELIVERY_SCHEDULES ds ON sh.shipment_id = ds.shipment_id
GROUP BY cr.carrier_name, dr.route_name;

-- ============================================================================
-- SAMPLE SELECT QUERIES EXECUTING THE ANALYTICAL REPORTS
-- ============================================================================

-- Query 1: Current stock across all warehouses (FR-47)
SELECT * FROM VW_INVENTORY_BY_WAREHOUSE ORDER BY warehouse_code, location_code;

-- Query 2: Products below reorder level requiring replenishment (FR-48)
SELECT * FROM VW_LOW_STOCK_REPORT ORDER BY shortage_qty DESC;

-- Query 3: Warehouse zone capacity utilization % (FR-49)
SELECT * FROM VW_WAREHOUSE_UTILIZATION ORDER BY utilization_pct DESC;

-- Query 4: Open or partially received Purchase Orders (FR-50)
SELECT * FROM VW_INBOUND_RECEIVING_REPORT WHERE outstanding_quantity > 0;

-- Query 5: Delayed shipments analysis (FR-51 & FR-52)
SELECT * FROM VW_SHIPMENT_DELAY_ANALYSIS WHERE delay_minutes > 0;

-- Query 6: Slow-moving products with lowest 90-day outbound volume (FR-53)
SELECT * FROM VW_SLOW_MOVING_PRODUCTS ORDER BY outbound_qty_last_90_days ASC;

-- Query 7: Complete traceable inventory movement ledger (FR-54)
SELECT * FROM VW_INVENTORY_TRANSACTION_HISTORY ORDER BY transaction_date DESC;

-- Query 8: Physical cycle count variances (FR-55)
SELECT * FROM VW_CYCLE_COUNT_DISCREPANCIES ORDER BY ABS(discrepancy_quantity) DESC;

-- Query 9: Carrier & route delivery KPI summary (FR-56)
SELECT * FROM VW_DELIVERY_PERFORMANCE ORDER BY successful_deliveries DESC;
