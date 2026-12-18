-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 04_programming/functions.sql
-- Description : Reusable PL/SQL business calculation & validation functions
-- ============================================================================

SET DEFINE OFF;

-- 1. Get total available stock for a product across a specific warehouse
CREATE OR REPLACE FUNCTION fn_get_available_stock (
    p_product_id   IN NUMBER,
    p_warehouse_id IN NUMBER
) RETURN NUMBER IS
    v_available NUMBER(14,3) := 0;
BEGIN
    SELECT NVL(SUM(ib.quantity_available), 0)
      INTO v_available
      FROM INVENTORY_BALANCES ib
      JOIN STORAGE_LOCATIONS sl ON ib.location_id = sl.location_id
      JOIN WAREHOUSE_ZONES wz   ON sl.zone_id = wz.zone_id
     WHERE ib.product_id = p_product_id
       AND wz.warehouse_id = p_warehouse_id;

    RETURN v_available;
END fn_get_available_stock;
/

-- 2. Convert product quantity between two Units of Measure (UOM)
CREATE OR REPLACE FUNCTION fn_convert_uom_quantity (
    p_product_id  IN NUMBER,
    p_from_uom_id IN NUMBER,
    p_to_uom_id   IN NUMBER,
    p_quantity    IN NUMBER
) RETURN NUMBER IS
    v_factor NUMBER(14,6);
BEGIN
    IF p_from_uom_id = p_to_uom_id THEN
        RETURN p_quantity;
    END IF;

    SELECT conversion_factor
      INTO v_factor
      FROM PRODUCT_UOM_CONVERSIONS
     WHERE product_id = p_product_id
       AND from_uom_id = p_from_uom_id
       AND to_uom_id = p_to_uom_id;

    RETURN ROUND(p_quantity * v_factor, 3);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        -- Try reverse conversion if defined
        BEGIN
            SELECT conversion_factor
              INTO v_factor
              FROM PRODUCT_UOM_CONVERSIONS
             WHERE product_id = p_product_id
               AND from_uom_id = p_to_uom_id
               AND to_uom_id = p_from_uom_id;

            RETURN ROUND(p_quantity / v_factor, 3);
        EXCEPTION
            WHEN NO_DATA_FOUND THEN
                RAISE_APPLICATION_ERROR(-20001, 'No UOM conversion rule defined for product ID ' || p_product_id);
        END;
END fn_convert_uom_quantity;
/

-- 3. Calculate warehouse utilization percentage
CREATE OR REPLACE FUNCTION fn_get_warehouse_utilization (
    p_warehouse_id IN NUMBER
) RETURN NUMBER IS
    v_total_cap NUMBER(12,2);
    v_used_cap  NUMBER(14,3);
BEGIN
    SELECT total_capacity
      INTO v_total_cap
      FROM WAREHOUSES
     WHERE warehouse_id = p_warehouse_id;

    SELECT NVL(SUM(ib.quantity_on_hand), 0)
      INTO v_used_cap
      FROM INVENTORY_BALANCES ib
      JOIN STORAGE_LOCATIONS sl ON ib.location_id = sl.location_id
      JOIN WAREHOUSE_ZONES wz   ON sl.zone_id = wz.zone_id
     WHERE wz.warehouse_id = p_warehouse_id;

    IF v_total_cap <= 0 THEN
        RETURN 0;
    END IF;

    RETURN ROUND((v_used_cap / v_total_cap) * 100, 2);
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RAISE_APPLICATION_ERROR(-20002, 'Warehouse ID ' || p_warehouse_id || ' not found.');
END fn_get_warehouse_utilization;
/
