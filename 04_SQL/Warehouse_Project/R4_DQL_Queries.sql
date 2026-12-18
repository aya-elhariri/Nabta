-- ============================================================================
-- DELIVERABLE R#4: DQL REPORTING QUERIES (JOINS, AGGREGATES, CONDITIONS, SET OPS)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- Project     : Warehouse & Logistics Management System (56 Tables / 9 Modules)
-- Instructions: Highlight ONE query at a time (from SELECT to ;) and press Ctrl+Enter
-- ============================================================================

SET DEFINE OFF;

-- ============================================================================
-- Q1: Full Inventory Breakdown Across Warehouses, Zones & Lots
-- Features: Multiple INNER JOINs, LEFT JOIN, WHERE Conditions, ORDER BY
-- ============================================================================
SELECT
    w.warehouse_code,
    w.warehouse_name,
    wz.zone_name,
    sl.location_code,
    p.sku,
    p.product_name,
    NVL(il.lot_number, 'NO-LOT') AS lot_number,
    ib.quantity_on_hand,
    ib.quantity_reserved,
    ib.quantity_available
FROM INVENTORY_BALANCES ib
JOIN STORAGE_LOCATIONS sl   ON ib.location_id = sl.location_id
JOIN WAREHOUSE_ZONES wz     ON sl.zone_id = wz.zone_id
JOIN WAREHOUSES w           ON wz.warehouse_id = w.warehouse_id
JOIN PRODUCTS p             ON ib.product_id = p.product_id
LEFT JOIN INVENTORY_LOTS il ON ib.lot_id = il.lot_id
WHERE w.warehouse_status = 'ACTIVE'
  AND ib.quantity_on_hand > 0
ORDER BY w.warehouse_code, p.sku;

-- ============================================================================
-- Q2: Low Stock Replenishment Report
-- Features: CROSS JOIN, LEFT JOINs, Aggregate Function (SUM), GROUP BY, HAVING
-- ============================================================================
SELECT
    w.warehouse_code,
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
GROUP BY
    w.warehouse_code,
    p.sku,
    p.product_name,
    p.reorder_level,
    p.reorder_quantity
HAVING NVL(SUM(ib.quantity_available), 0) < p.reorder_level
ORDER BY shortage_qty DESC;

-- ============================================================================
-- Q3: Warehouse Zone Capacity Utilization Report
-- Features: JOINs, Aggregate Function (SUM), ROUND/NULLIF Calculation, GROUP BY
-- ============================================================================
SELECT
    w.warehouse_code,
    wz.zone_code,
    wz.zone_type,
    wz.zone_capacity,
    NVL(SUM(ib.quantity_on_hand), 0) AS occupied_qty,
    ROUND((NVL(SUM(ib.quantity_on_hand), 0) / NULLIF(wz.zone_capacity, 0)) * 100, 2) AS utilization_pct
FROM WAREHOUSES w
JOIN WAREHOUSE_ZONES wz         ON wz.warehouse_id = w.warehouse_id
LEFT JOIN STORAGE_LOCATIONS sl  ON sl.zone_id = wz.zone_id
LEFT JOIN INVENTORY_BALANCES ib ON ib.location_id = sl.location_id
GROUP BY w.warehouse_code, wz.zone_code, wz.zone_type, wz.zone_capacity
ORDER BY utilization_pct DESC;

-- ============================================================================
-- Q4: Inbound Purchase Order Ordered vs. Received Quantities
-- Features: Composite Foreign Key JOIN, Aggregate (SUM), GROUP BY
-- ============================================================================
SELECT
    po.po_number,
    s.supplier_name,
    p.sku,
    p.product_name,
    pol.ordered_quantity,
    NVL(SUM(grl.received_quantity), 0) AS received_quantity,
    (pol.ordered_quantity - NVL(SUM(grl.received_quantity), 0)) AS remaining_quantity
FROM PURCHASE_ORDERS po
JOIN SUPPLIERS s              ON po.supplier_id = s.supplier_id
JOIN PURCHASE_ORDER_LINES pol ON po.purchase_order_id = pol.purchase_order_id
JOIN PRODUCTS p               ON pol.product_id = p.product_id
LEFT JOIN GOODS_RECEIPT_LINES grl
    ON pol.purchase_order_id = grl.purchase_order_id
   AND pol.line_number = grl.po_line_number
GROUP BY po.po_number, s.supplier_name, p.sku, p.product_name, pol.ordered_quantity
ORDER BY po.po_number;

-- ============================================================================
-- Q5: Outbound Shipment Delay Analysis
-- Features: 5-Table INNER JOIN, Conditional CASE Expressions, Timestamp Arithmetic
-- ============================================================================
SELECT
    sh.shipment_number,
    so.order_number,
    c.customer_name,
    cr.carrier_name,
    ds.planned_dispatch_at,
    ds.expected_delivery_at,
    ds.actual_delivery_at,
    CASE
        WHEN ds.actual_delivery_at > ds.expected_delivery_at THEN
            ROUND((CAST(ds.actual_delivery_at AS DATE) - CAST(ds.expected_delivery_at AS DATE)) * 24 * 60, 1)
        ELSE 0
    END AS delay_minutes,
    CASE
        WHEN ds.actual_delivery_at > ds.expected_delivery_at THEN 'DELAYED'
        ELSE 'ON_TIME'
    END AS delivery_timeliness
FROM SHIPMENTS sh
JOIN SALES_ORDERS so         ON sh.sales_order_id = so.sales_order_id
JOIN CUSTOMERS c             ON so.customer_id = c.customer_id
JOIN CARRIERS cr             ON sh.carrier_id = cr.carrier_id
JOIN DELIVERY_SCHEDULES ds   ON sh.shipment_id = ds.shipment_id
ORDER BY delay_minutes DESC;

-- ============================================================================
-- Q6: Combined Active Business Partners (Suppliers & Customers)
-- Features: SET OPERATOR (UNION), WHERE Conditions, ORDER BY
-- ============================================================================
SELECT
    supplier_code AS partner_code,
    supplier_name AS partner_name,
    email,
    phone,
    'SUPPLIER'    AS partner_role
FROM SUPPLIERS
WHERE supplier_status = 'ACTIVE'
UNION
SELECT
    customer_code AS partner_code,
    customer_name AS partner_name,
    email,
    phone,
    'CUSTOMER'    AS partner_role
FROM CUSTOMERS
WHERE customer_status = 'ACTIVE'
ORDER BY partner_role, partner_code;

-- ============================================================================
-- Q7: Products Both Supplied by Vendors AND Ordered by Customers
-- Features: SET OPERATOR (INTERSECT)
-- ============================================================================
SELECT product_id FROM SUPPLIER_PRODUCTS
INTERSECT
SELECT product_id FROM SALES_ORDER_LINES;

-- ============================================================================
-- Q8: Active Products Never Shipped Outbound Yet
-- Features: SET OPERATOR (MINUS) with JOIN & WHERE Condition
-- ============================================================================
SELECT product_id, sku, product_name
FROM PRODUCTS
WHERE product_status = 'ACTIVE'
MINUS
SELECT DISTINCT p.product_id, p.sku, p.product_name
FROM PRODUCTS p
JOIN INVENTORY_TRANSACTIONS it ON p.product_id = it.product_id
WHERE it.transaction_type = 'SHIPMENT';

-- ============================================================================
-- Q9: Carrier & Route Delivery Performance Summary
-- Features: JOINs, Multiple Aggregates (COUNT DISTINCT, SUM CASE, COUNT), HAVING
-- ============================================================================
SELECT
    cr.carrier_name,
    NVL(dr.route_name, 'Direct') AS route_name,
    COUNT(DISTINCT sh.shipment_id) AS shipments_count,
    SUM(CASE WHEN sh.shipment_status = 'DELIVERED' THEN 1 ELSE 0 END) AS delivered_count,
    COUNT(da.attempt_id) AS total_delivery_attempts
FROM CARRIERS cr
JOIN SHIPMENTS sh              ON cr.carrier_id = sh.carrier_id
LEFT JOIN DELIVERY_ROUTES dr   ON sh.route_id = dr.route_id
LEFT JOIN DELIVERY_ATTEMPTS da ON sh.shipment_id = da.shipment_id
GROUP BY cr.carrier_name, dr.route_name
HAVING COUNT(DISTINCT sh.shipment_id) >= 1
ORDER BY shipments_count DESC;
