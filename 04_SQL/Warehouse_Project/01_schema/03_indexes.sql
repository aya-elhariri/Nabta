-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 01_schema/03_indexes.sql
-- Description : Function-based unique indexes and FK/query performance indexes
-- ============================================================================

SET DEFINE OFF;

-- 1. CRITICAL ORACLE FUNCTION-BASED UNIQUE INDEX FOR NULLABLE LOT_ID
-- Prevents duplicate (product_id, location_id, NULL) rows in INVENTORY_BALANCES
CREATE UNIQUE INDEX uq_inv_bal_prod_loc_lot
    ON INVENTORY_BALANCES (product_id, location_id, NVL(lot_id, -1));

-- 2. FOREIGN KEY & FREQUENT SEARCH PERFORMANCE INDEXES
CREATE INDEX idx_wh_zones_wh_id          ON WAREHOUSE_ZONES (warehouse_id);
CREATE INDEX idx_storage_loc_zone_id     ON STORAGE_LOCATIONS (zone_id);
CREATE INDEX idx_storage_loc_type_id     ON STORAGE_LOCATIONS (location_type_id);
CREATE INDEX idx_wh_staff_wh_emp         ON WAREHOUSE_STAFF_ASSIGNMENTS (warehouse_id, employee_id);

CREATE INDEX idx_products_category       ON PRODUCTS (category_id);
CREATE INDEX idx_products_name           ON PRODUCTS (product_name);

CREATE INDEX idx_inv_lots_expiry         ON INVENTORY_LOTS (expiry_date, lot_status);
CREATE INDEX idx_inv_bal_location        ON INVENTORY_BALANCES (location_id);
CREATE INDEX idx_inv_bal_lot             ON INVENTORY_BALANCES (lot_id);

CREATE INDEX idx_inv_tx_prod_date        ON INVENTORY_TRANSACTIONS (product_id, transaction_date);
CREATE INDEX idx_inv_tx_loc_date         ON INVENTORY_TRANSACTIONS (location_id, transaction_date);
CREATE INDEX idx_inv_tx_grn              ON INVENTORY_TRANSACTIONS (goods_receipt_id);
CREATE INDEX idx_inv_tx_adj              ON INVENTORY_TRANSACTIONS (adjustment_id);
CREATE INDEX idx_inv_tx_transfer         ON INVENTORY_TRANSACTIONS (transfer_id);
CREATE INDEX idx_inv_tx_shipment         ON INVENTORY_TRANSACTIONS (shipment_id);

CREATE INDEX idx_po_supplier_status      ON PURCHASE_ORDERS (supplier_id, po_status);
CREATE INDEX idx_po_warehouse            ON PURCHASE_ORDERS (warehouse_id);
CREATE INDEX idx_grn_po_id               ON GOODS_RECEIPTS (purchase_order_id);

CREATE INDEX idx_cust_addr_cust_id       ON CUSTOMER_ADDRESSES (customer_id);
CREATE INDEX idx_so_cust_status          ON SALES_ORDERS (customer_id, order_status);
CREATE INDEX idx_so_wh_date              ON SALES_ORDERS (warehouse_id, order_date);
CREATE INDEX idx_so_lines_product        ON SALES_ORDER_LINES (product_id);
CREATE INDEX idx_inv_res_balance         ON INVENTORY_RESERVATIONS (balance_id, reservation_status);
CREATE INDEX idx_pick_tasks_emp_status   ON PICK_TASKS (assigned_to, pick_status);

CREATE INDEX idx_shipments_so_id         ON SHIPMENTS (sales_order_id);
CREATE INDEX idx_shipments_carrier_stat  ON SHIPMENTS (carrier_id, shipment_status);
CREATE INDEX idx_shipments_route_id      ON SHIPMENTS (route_id);
CREATE INDEX idx_del_sched_shipment      ON DELIVERY_SCHEDULES (shipment_id, expected_delivery_at);
CREATE INDEX idx_trk_events_shp_time     ON TRACKING_EVENTS (shipment_id, event_timestamp);
CREATE INDEX idx_shp_loc_upd_shp_time    ON SHIPMENT_LOCATION_UPDATES (shipment_id, recorded_at);

CREATE INDEX idx_sys_alerts_status       ON SYSTEM_ALERTS (alert_status, severity);
CREATE INDEX idx_audit_logs_entity_time  ON AUDIT_LOGS (entity_name, action_timestamp);
CREATE INDEX idx_audit_logs_user         ON AUDIT_LOGS (user_id);
