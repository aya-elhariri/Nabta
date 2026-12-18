-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 05_testing/test_cases.sql
-- Description : Verification test cases for constraints, functions, procedures,
--               triggers, and analytical views
-- ============================================================================

SET SERVEROUTPUT ON;

-- ============================================================================
-- TEST CASE 1: Verify All 56 Tables Exist in User Schema
-- ============================================================================
SELECT COUNT(*) AS total_created_tables
  FROM user_tables;

-- ============================================================================
-- TEST CASE 2: Test PL/SQL Functions (Available Stock, UOM Conversion, Utilization)
-- ============================================================================
SELECT
    fn_get_available_stock(1, 1) AS cairo_scanner_avail_qty,
    fn_convert_uom_quantity(1, 3, 1, 5) AS five_cases_in_pieces,
    fn_get_warehouse_utilization(1) AS cairo_hub_utilization_pct
FROM DUAL;

-- ============================================================================
-- TEST CASE 3: Test Stored Procedure sp_receive_goods_line (Inbound Receiving)
-- ============================================================================
BEGIN
    sp_receive_goods_line(
        p_goods_receipt_id  => 2,
        p_line_number       => 2,
        p_purchase_order_id => 2,
        p_po_line_number    => 1,
        p_dest_location_id  => 3,
        p_lot_id            => 1,
        p_received_qty      => 150,
        p_received_by       => 4
    );
    DBMS_OUTPUT.PUT_LINE('TC3 PASSED: Goods receipt line processed and balance updated.');
END;
/

-- Verify PO-2026-0002 now has 600 received out of 600 ordered (0 outstanding)
SELECT po_number, sku, ordered_quantity, total_received_quantity, outstanding_quantity
  FROM VW_INBOUND_RECEIVING_REPORT
 WHERE po_number = 'PO-2026-0002';

-- ============================================================================
-- TEST CASE 4: Test Trigger trg_inv_bal_low_stock_alert (Automatic Alert Generation)
-- ============================================================================
-- Reduce Product 1 at Location 1 from 200 to 45 (below reorder_level 50)
UPDATE INVENTORY_BALANCES
   SET quantity_on_hand = 45
 WHERE balance_id = 1;
COMMIT;

-- Verify automatic alert was created in SYSTEM_ALERTS
SELECT alert_id, balance_id, alert_title, severity, alert_status
  FROM SYSTEM_ALERTS
 WHERE balance_id = 1;

-- ============================================================================
-- TEST CASE 5: Negative Constraint Tests (Expected Integrity Failures)
-- ============================================================================

-- 5A: Attempt to insert duplicate NULL-lot balance (Blocked by uq_inv_bal_prod_loc_lot)
BEGIN
    INSERT INTO INVENTORY_BALANCES (product_id, location_id, lot_id, quantity_on_hand, quantity_reserved)
    VALUES (1, 1, NULL, 10, 0);
    DBMS_OUTPUT.PUT_LINE('TC5A FAILED: Duplicate balance was unexpectedly allowed.');
EXCEPTION
    WHEN DUP_VAL_ON_INDEX THEN
        DBMS_OUTPUT.PUT_LINE('TC5A PASSED: Oracle function-based unique index prevented duplicate NULL-lot balance.');
END;
/

-- 5B: Attempt to delete an immutable audit log record (Blocked by trg_immutable_audit_logs)
BEGIN
    DELETE FROM AUDIT_LOGS WHERE audit_id = 1;
    DBMS_OUTPUT.PUT_LINE('TC5B FAILED: Audit log deletion was unexpectedly allowed.');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('TC5B PASSED: Immutable audit log protection triggered -> ' || SQLERRM);
END;
/

-- 5C: Attempt to insert INVENTORY_TRANSACTIONS with zero source FKs (Blocked by ck_inv_tx_single_source)
BEGIN
    INSERT INTO INVENTORY_TRANSACTIONS (product_id, location_id, performed_by, transaction_type, quantity_change)
    VALUES (1, 1, 2, 'RECEIPT', 10);
    DBMS_OUTPUT.PUT_LINE('TC5C FAILED: Orphan inventory transaction was allowed.');
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE('TC5C PASSED: Single-source CHECK constraint blocked orphan transaction -> ' || SQLERRM);
END;
/
