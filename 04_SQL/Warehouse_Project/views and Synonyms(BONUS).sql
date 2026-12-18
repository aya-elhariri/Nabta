SET DEFINE OFF;

-- 1. Additional Useful Views for the Warehouse & Logistics System
CREATE OR REPLACE VIEW VW_ACTIVE_RESERVATIONS AS
SELECT
    ir.reservation_id,
    so.order_number,
    c.customer_name,
    p.sku,
    p.product_name,
    sl.location_code,
    ir.reserved_quantity,
    ir.reservation_status
FROM INVENTORY_RESERVATIONS ir
JOIN SALES_ORDER_LINES sol ON ir.sales_order_id = sol.sales_order_id
                           AND ir.order_line_number = sol.line_number
JOIN SALES_ORDERS so       ON so.sales_order_id = sol.sales_order_id
JOIN CUSTOMERS c           ON c.customer_id = so.customer_id
JOIN PRODUCTS p            ON p.product_id = sol.product_id
JOIN INVENTORY_BALANCES ib ON ib.balance_id = ir.balance_id
JOIN STORAGE_LOCATIONS sl  ON sl.location_id = ib.location_id;

CREATE OR REPLACE VIEW VW_OPEN_SYSTEM_ALERTS AS
SELECT
    sa.alert_id,
    ar.rule_name,
    sa.alert_title,
    sa.alert_message,
    sa.severity,
    sa.alert_status,
    sa.generated_at
FROM SYSTEM_ALERTS sa
JOIN ALERT_RULES ar ON sa.alert_rule_id = ar.alert_rule_id
WHERE sa.alert_status = 'OPEN';

-- 2. Synonyms for Core Tables & Views (Shorter, cleaner names)
CREATE OR REPLACE SYNONYM syn_warehouses       FOR WAREHOUSES;
CREATE OR REPLACE SYNONYM syn_products         FOR PRODUCTS;
CREATE OR REPLACE SYNONYM syn_inv_balances     FOR INVENTORY_BALANCES;
CREATE OR REPLACE SYNONYM syn_inv_transactions FOR INVENTORY_TRANSACTIONS;
CREATE OR REPLACE SYNONYM syn_purchase_orders  FOR PURCHASE_ORDERS;
CREATE OR REPLACE SYNONYM syn_sales_orders     FOR SALES_ORDERS;
CREATE OR REPLACE SYNONYM syn_shipments        FOR SHIPMENTS;
CREATE OR REPLACE SYNONYM syn_system_alerts    FOR SYSTEM_ALERTS;

CREATE OR REPLACE SYNONYM syn_vw_inv_wh        FOR VW_INVENTORY_BY_WAREHOUSE;
CREATE OR REPLACE SYNONYM syn_vw_low_stock     FOR VW_LOW_STOCK_REPORT;
CREATE OR REPLACE SYNONYM syn_vw_wh_util       FOR VW_WAREHOUSE_UTILIZATION;
CREATE OR REPLACE SYNONYM syn_vw_delay_report  FOR VW_SHIPMENT_DELAY_ANALYSIS;
CREATE OR REPLACE SYNONYM syn_vw_reservations  FOR VW_ACTIVE_RESERVATIONS;
CREATE OR REPLACE SYNONYM syn_vw_open_alerts   FOR VW_OPEN_SYSTEM_ALERTS;


--da 3shan n test 
SELECT * FROM syn_vw_open_alerts;
SELECT * FROM syn_products;