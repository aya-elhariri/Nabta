-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 04_programming/triggers.sql
-- Description : Automated triggers for low-stock alerts, transfer warehouse
--               validation, and immutable audit log protection
-- ============================================================================

SET DEFINE OFF;

-- 1. Trigger: Automatically generate a SYSTEM_ALERT when stock drops below reorder_level (FR-39 & FR-40)
CREATE OR REPLACE TRIGGER trg_inv_bal_low_stock_alert
AFTER INSERT OR UPDATE OF quantity_on_hand, quantity_reserved ON INVENTORY_BALANCES
FOR EACH ROW
DECLARE
    v_reorder_level NUMBER(12,3);
    v_prod_name     VARCHAR2(150);
    v_sku           VARCHAR2(50);
    v_rule_id       NUMBER(10);
    v_open_alerts   NUMBER;
    v_new_avail     NUMBER(14,3);
BEGIN
    v_new_avail := :NEW.quantity_on_hand - :NEW.quantity_reserved;

    SELECT reorder_level, product_name, sku
      INTO v_reorder_level, v_prod_name, v_sku
      FROM PRODUCTS
     WHERE product_id = :NEW.product_id;

    IF v_new_avail < v_reorder_level THEN
        -- Check if an active low-stock rule exists
        BEGIN
            SELECT alert_rule_id
              INTO v_rule_id
              FROM ALERT_RULES
             WHERE rule_type = 'LOW_STOCK'
               AND is_active = 'Y'
               AND ROWNUM = 1;

            -- Prevent duplicate OPEN alerts for the same balance_id
            SELECT COUNT(*)
              INTO v_open_alerts
              FROM SYSTEM_ALERTS
             WHERE balance_id = :NEW.balance_id
               AND alert_status = 'OPEN';

            IF v_open_alerts = 0 THEN
                INSERT INTO SYSTEM_ALERTS (
                    alert_rule_id, balance_id, alert_title, alert_message, severity, alert_status
                ) VALUES (
                    v_rule_id,
                    :NEW.balance_id,
                    'Low Stock Warning: ' || v_sku,
                    'Product "' || v_prod_name || '" available stock (' || v_new_avail ||
                    ') fell below reorder threshold (' || v_reorder_level || ').',
                    'HIGH',
                    'OPEN'
                );
            END IF;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                NULL; -- No active LOW_STOCK rule configured
        END;
    END IF;
END trg_inv_bal_low_stock_alert;
/

-- 2. Trigger: Validate that STOCK_TRANSFER_LINES locations belong to the header warehouses (Section 8.3)
CREATE OR REPLACE TRIGGER trg_validate_transfer_line_wh
BEFORE INSERT OR UPDATE ON STOCK_TRANSFER_LINES
FOR EACH ROW
DECLARE
    v_hdr_src_wh NUMBER(10);
    v_hdr_dst_wh NUMBER(10);
    v_loc_src_wh NUMBER(10);
    v_loc_dst_wh NUMBER(10);
BEGIN
    SELECT source_warehouse_id, destination_warehouse_id
      INTO v_hdr_src_wh, v_hdr_dst_wh
      FROM STOCK_TRANSFERS
     WHERE transfer_id = :NEW.transfer_id;

    SELECT wz.warehouse_id
      INTO v_loc_src_wh
      FROM STORAGE_LOCATIONS sl
      JOIN WAREHOUSE_ZONES wz ON sl.zone_id = wz.zone_id
     WHERE sl.location_id = :NEW.source_location_id;

    SELECT wz.warehouse_id
      INTO v_loc_dst_wh
      FROM STORAGE_LOCATIONS sl
      JOIN WAREHOUSE_ZONES wz ON sl.zone_id = wz.zone_id
     WHERE sl.location_id = :NEW.destination_location_id;

    IF v_loc_src_wh <> v_hdr_src_wh THEN
        RAISE_APPLICATION_ERROR(-20031, 'Source location does not belong to the transfer source warehouse.');
    END IF;

    IF v_loc_dst_wh <> v_hdr_dst_wh THEN
        RAISE_APPLICATION_ERROR(-20032, 'Destination location does not belong to the transfer destination warehouse.');
    END IF;
END trg_validate_transfer_line_wh;
/

-- 3. Trigger: Prevent UPDATE or DELETE on immutable AUDIT_LOGS & INVENTORY_TRANSACTIONS (Section 8.6)
CREATE OR REPLACE TRIGGER trg_immutable_audit_logs
BEFORE UPDATE OR DELETE ON AUDIT_LOGS
BEGIN
    RAISE_APPLICATION_ERROR(-20090, 'AUDIT_LOGS is an immutable compliance table; updates and deletions are prohibited.');
END trg_immutable_audit_logs;
/

CREATE OR REPLACE TRIGGER trg_immutable_inv_transactions
BEFORE UPDATE OR DELETE ON INVENTORY_TRANSACTIONS
BEGIN
    RAISE_APPLICATION_ERROR(-20091, 'INVENTORY_TRANSACTIONS is an immutable ledger; use STOCK_ADJUSTMENTS for corrections.');
END trg_immutable_inv_transactions;
/
