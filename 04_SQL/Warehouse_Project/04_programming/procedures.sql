-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 04_programming/procedures.sql
-- Description : Core transactional PL/SQL stored procedures for WMS workflows
-- ============================================================================

SET DEFINE OFF;

-- 1. Process Inbound Goods Receipt Line: updates INVENTORY_BALANCES & logs INVENTORY_TRANSACTIONS
CREATE OR REPLACE PROCEDURE sp_receive_goods_line (
    p_goods_receipt_id  IN NUMBER,
    p_line_number       IN NUMBER,
    p_purchase_order_id IN NUMBER,
    p_po_line_number    IN NUMBER,
    p_dest_location_id  IN NUMBER,
    p_lot_id            IN NUMBER,
    p_received_qty      IN NUMBER,
    p_received_by       IN NUMBER
) AS
    v_product_id NUMBER(10);
    v_balance_id NUMBER(10);
BEGIN
    -- Derive product_id from PURCHASE_ORDER_LINES (3NF compliant)
    SELECT product_id
      INTO v_product_id
      FROM PURCHASE_ORDER_LINES
     WHERE purchase_order_id = p_purchase_order_id
       AND line_number = p_po_line_number;

    -- Insert the goods receipt line
    INSERT INTO GOODS_RECEIPT_LINES (
        goods_receipt_id, line_number, purchase_order_id, po_line_number,
        destination_location_id, lot_id, received_quantity
    ) VALUES (
        p_goods_receipt_id, p_line_number, p_purchase_order_id, p_po_line_number,
        p_dest_location_id, p_lot_id, p_received_qty
    );

    -- Upsert INVENTORY_BALANCES using NVL(lot_id, -1) matching logic
    BEGIN
        SELECT balance_id
          INTO v_balance_id
          FROM INVENTORY_BALANCES
         WHERE product_id = v_product_id
           AND location_id = p_dest_location_id
           AND NVL(lot_id, -1) = NVL(p_lot_id, -1)
           FOR UPDATE;

        UPDATE INVENTORY_BALANCES
           SET quantity_on_hand = quantity_on_hand + p_received_qty,
               last_updated_at  = CURRENT_TIMESTAMP
         WHERE balance_id = v_balance_id;
    EXCEPTION
        WHEN NO_DATA_FOUND THEN
            INSERT INTO INVENTORY_BALANCES (
                product_id, location_id, lot_id, quantity_on_hand, quantity_reserved
            ) VALUES (
                v_product_id, p_dest_location_id, p_lot_id, p_received_qty, 0
            );
    END;

    -- Record immutable stock movement transaction with explicit goods_receipt_id FK
    INSERT INTO INVENTORY_TRANSACTIONS (
        product_id, location_id, lot_id, performed_by,
        goods_receipt_id, transaction_type, quantity_change, notes
    ) VALUES (
        v_product_id, p_dest_location_id, p_lot_id, p_received_by,
        p_goods_receipt_id, 'RECEIPT', p_received_qty,
        'Auto-posted from GRN #' || p_goods_receipt_id || ' Line #' || p_line_number
    );

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_receive_goods_line;
/

-- 2. Reserve Inventory for a Sales Order Line (FR-26)
CREATE OR REPLACE PROCEDURE sp_reserve_order_stock (
    p_sales_order_id    IN NUMBER,
    p_order_line_number IN NUMBER,
    p_balance_id        IN NUMBER,
    p_reserve_qty       IN NUMBER
) AS
    v_avail_qty NUMBER(14,3);
BEGIN
    SELECT quantity_available
      INTO v_avail_qty
      FROM INVENTORY_BALANCES
     WHERE balance_id = p_balance_id
       FOR UPDATE;

    IF v_avail_qty < p_reserve_qty THEN
        RAISE_APPLICATION_ERROR(-20010, 'Insufficient available stock in balance ID ' || p_balance_id ||
                                        '. Available: ' || v_avail_qty || ', Requested: ' || p_reserve_qty);
    END IF;

    -- Lock reserved quantity in INVENTORY_BALANCES
    UPDATE INVENTORY_BALANCES
       SET quantity_reserved = quantity_reserved + p_reserve_qty,
           last_updated_at   = CURRENT_TIMESTAMP
     WHERE balance_id = p_balance_id;

    -- Create active reservation record
    INSERT INTO INVENTORY_RESERVATIONS (
        sales_order_id, order_line_number, balance_id, reserved_quantity, reservation_status
    ) VALUES (
        p_sales_order_id, p_order_line_number, p_balance_id, p_reserve_qty, 'ACTIVE'
    );

    -- Update order line status
    UPDATE SALES_ORDER_LINES
       SET line_status = 'RESERVED'
     WHERE sales_order_id = p_sales_order_id
       AND line_number = p_order_line_number;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_reserve_order_stock;
/

-- 3. Execute Stock Transfer Between Storage Locations / Warehouses (FR-12 & FR-13)
CREATE OR REPLACE PROCEDURE sp_execute_stock_transfer (
    p_transfer_id  IN NUMBER,
    p_executed_by  IN NUMBER
) AS
    v_src_avail NUMBER(14,3);
    v_dst_bal   NUMBER(10);
BEGIN
    FOR rec IN (
        SELECT line_number, product_id, lot_id, source_location_id, destination_location_id, quantity_transferred
          FROM STOCK_TRANSFER_LINES
         WHERE transfer_id = p_transfer_id
         ORDER BY line_number
    ) LOOP
        -- Verify sufficient unreserved stock at source location
        SELECT quantity_available
          INTO v_src_avail
          FROM INVENTORY_BALANCES
         WHERE product_id = rec.product_id
           AND location_id = rec.source_location_id
           AND NVL(lot_id, -1) = NVL(rec.lot_id, -1)
           FOR UPDATE;

        IF v_src_avail < rec.quantity_transferred THEN
            RAISE_APPLICATION_ERROR(-20020, 'Insufficient unreserved stock at source location ID ' || rec.source_location_id);
        END IF;

        -- Deduct from source location
        UPDATE INVENTORY_BALANCES
           SET quantity_on_hand = quantity_on_hand - rec.quantity_transferred,
               last_updated_at  = CURRENT_TIMESTAMP
         WHERE product_id = rec.product_id
           AND location_id = rec.source_location_id
           AND NVL(lot_id, -1) = NVL(rec.lot_id, -1);

        -- Add to destination location (upsert)
        BEGIN
            SELECT balance_id
              INTO v_dst_bal
              FROM INVENTORY_BALANCES
             WHERE product_id = rec.product_id
               AND location_id = rec.destination_location_id
               AND NVL(lot_id, -1) = NVL(rec.lot_id, -1)
               FOR UPDATE;

            UPDATE INVENTORY_BALANCES
               SET quantity_on_hand = quantity_on_hand + rec.quantity_transferred,
                   last_updated_at  = CURRENT_TIMESTAMP
             WHERE balance_id = v_dst_bal;
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                INSERT INTO INVENTORY_BALANCES (
                    product_id, location_id, lot_id, quantity_on_hand, quantity_reserved
                ) VALUES (
                    rec.product_id, rec.destination_location_id, rec.lot_id, rec.quantity_transferred, 0
                );
        END;

        -- Log paired TRANSFER_OUT and TRANSFER_IN transactions
        INSERT INTO INVENTORY_TRANSACTIONS (
            product_id, location_id, lot_id, performed_by, transfer_id, transaction_type, quantity_change, notes
        ) VALUES (
            rec.product_id, rec.source_location_id, rec.lot_id, p_executed_by,
            p_transfer_id, 'TRANSFER_OUT', -rec.quantity_transferred, 'Stock transfer outbound leg'
        );

        INSERT INTO INVENTORY_TRANSACTIONS (
            product_id, location_id, lot_id, performed_by, transfer_id, transaction_type, quantity_change, notes
        ) VALUES (
            rec.product_id, rec.destination_location_id, rec.lot_id, p_executed_by,
            p_transfer_id, 'TRANSFER_IN', rec.quantity_transferred, 'Stock transfer inbound leg'
        );
    END LOOP;

    UPDATE STOCK_TRANSFERS
       SET transfer_status = 'COMPLETED'
     WHERE transfer_id = p_transfer_id;

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_execute_stock_transfer;
/

-- 4. Confirm Shipment Delivery & Record Proof of Delivery (FR-35)
CREATE OR REPLACE PROCEDURE sp_confirm_shipment_delivery (
    p_shipment_id    IN NUMBER,
    p_recipient_name IN VARCHAR2,
    p_signature_ref  IN VARCHAR2,
    p_photo_ref      IN VARCHAR2,
    p_notes          IN VARCHAR2
) AS
    v_so_id NUMBER(10);
BEGIN
    SELECT sales_order_id
      INTO v_so_id
      FROM SHIPMENTS
     WHERE shipment_id = p_shipment_id;

    -- Insert 1:1 Proof of Delivery record
    INSERT INTO PROOF_OF_DELIVERY (
        shipment_id, recipient_name, delivered_at, signature_reference, photo_reference, delivery_notes
    ) VALUES (
        p_shipment_id, p_recipient_name, CURRENT_TIMESTAMP, p_signature_ref, p_photo_ref, p_notes
    );

    -- Update Shipment & Sales Order statuses
    UPDATE SHIPMENTS
       SET shipment_status = 'DELIVERED'
     WHERE shipment_id = p_shipment_id;

    UPDATE SALES_ORDERS
       SET order_status = 'DELIVERED'
     WHERE sales_order_id = v_so_id;

    -- Update latest Delivery Schedule actual arrival timestamp
    UPDATE DELIVERY_SCHEDULES
       SET actual_delivery_at = CURRENT_TIMESTAMP,
           schedule_status    = CASE
                                    WHEN CURRENT_TIMESTAMP > expected_delivery_at THEN 'DELAYED'
                                    ELSE 'COMPLETED'
                                END
     WHERE shipment_id = p_shipment_id
       AND revision_number = (
           SELECT MAX(revision_number) FROM DELIVERY_SCHEDULES WHERE shipment_id = p_shipment_id
       );

    COMMIT;
EXCEPTION
    WHEN OTHERS THEN
        ROLLBACK;
        RAISE;
END sp_confirm_shipment_delivery;
/
