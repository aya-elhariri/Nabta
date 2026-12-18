-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 01_schema/02_constraints.sql
-- Description : Primary Keys, Foreign Keys, Unique Keys, and Check Constraints
-- ============================================================================

SET DEFINE OFF;

-- ============================================================================
-- 1. PRIMARY KEY CONSTRAINTS (56 Tables)
-- ============================================================================

ALTER TABLE WAREHOUSES                  ADD CONSTRAINT pk_warehouses PRIMARY KEY (warehouse_id);
ALTER TABLE WAREHOUSE_ZONES             ADD CONSTRAINT pk_warehouse_zones PRIMARY KEY (zone_id);
ALTER TABLE LOCATION_TYPES              ADD CONSTRAINT pk_location_types PRIMARY KEY (location_type_id);
ALTER TABLE STORAGE_LOCATIONS           ADD CONSTRAINT pk_storage_locations PRIMARY KEY (location_id);
ALTER TABLE EMPLOYEES                   ADD CONSTRAINT pk_employees PRIMARY KEY (employee_id);
ALTER TABLE WAREHOUSE_STAFF_ASSIGNMENTS ADD CONSTRAINT pk_wh_staff_assignments PRIMARY KEY (assignment_id);

ALTER TABLE PRODUCT_CATEGORIES          ADD CONSTRAINT pk_product_categories PRIMARY KEY (category_id);
ALTER TABLE UNITS_OF_MEASURE            ADD CONSTRAINT pk_units_of_measure PRIMARY KEY (uom_id);
ALTER TABLE PRODUCTS                    ADD CONSTRAINT pk_products PRIMARY KEY (product_id);
ALTER TABLE PRODUCT_UOM_CONVERSIONS     ADD CONSTRAINT pk_product_uom_conv PRIMARY KEY (conversion_id);

ALTER TABLE INVENTORY_LOTS              ADD CONSTRAINT pk_inventory_lots PRIMARY KEY (lot_id);
ALTER TABLE INVENTORY_BALANCES          ADD CONSTRAINT pk_inventory_balances PRIMARY KEY (balance_id);
ALTER TABLE INVENTORY_TRANSACTIONS      ADD CONSTRAINT pk_inventory_transactions PRIMARY KEY (transaction_id);
ALTER TABLE STOCK_ADJUSTMENTS           ADD CONSTRAINT pk_stock_adjustments PRIMARY KEY (adjustment_id);
ALTER TABLE STOCK_ADJUSTMENT_LINES      ADD CONSTRAINT pk_stock_adjustment_lines PRIMARY KEY (adjustment_id, line_number);
ALTER TABLE STOCK_TRANSFERS             ADD CONSTRAINT pk_stock_transfers PRIMARY KEY (transfer_id);
ALTER TABLE STOCK_TRANSFER_LINES        ADD CONSTRAINT pk_stock_transfer_lines PRIMARY KEY (transfer_id, line_number);
ALTER TABLE CYCLE_COUNTS                ADD CONSTRAINT pk_cycle_counts PRIMARY KEY (cycle_count_id);
ALTER TABLE CYCLE_COUNT_LINES           ADD CONSTRAINT pk_cycle_count_lines PRIMARY KEY (cycle_count_id, line_number);

ALTER TABLE SUPPLIERS                   ADD CONSTRAINT pk_suppliers PRIMARY KEY (supplier_id);
ALTER TABLE SUPPLIER_PRODUCTS           ADD CONSTRAINT pk_supplier_products PRIMARY KEY (supplier_product_id);
ALTER TABLE PURCHASE_REQUISITIONS       ADD CONSTRAINT pk_purchase_requisitions PRIMARY KEY (requisition_id);
ALTER TABLE PURCHASE_REQUISITION_LINES  ADD CONSTRAINT pk_purchase_req_lines PRIMARY KEY (requisition_id, line_number);
ALTER TABLE PURCHASE_ORDERS             ADD CONSTRAINT pk_purchase_orders PRIMARY KEY (purchase_order_id);
ALTER TABLE PURCHASE_ORDER_LINES        ADD CONSTRAINT pk_purchase_order_lines PRIMARY KEY (purchase_order_id, line_number);
ALTER TABLE GOODS_RECEIPTS              ADD CONSTRAINT pk_goods_receipts PRIMARY KEY (goods_receipt_id);
ALTER TABLE GOODS_RECEIPT_LINES         ADD CONSTRAINT pk_goods_receipt_lines PRIMARY KEY (goods_receipt_id, line_number);

ALTER TABLE CUSTOMERS                   ADD CONSTRAINT pk_customers PRIMARY KEY (customer_id);
ALTER TABLE CUSTOMER_ADDRESSES          ADD CONSTRAINT pk_customer_addresses PRIMARY KEY (address_id);
ALTER TABLE SALES_ORDERS                ADD CONSTRAINT pk_sales_orders PRIMARY KEY (sales_order_id);
ALTER TABLE SALES_ORDER_LINES           ADD CONSTRAINT pk_sales_order_lines PRIMARY KEY (sales_order_id, line_number);
ALTER TABLE ORDER_STATUS_HISTORY        ADD CONSTRAINT pk_order_status_history PRIMARY KEY (history_id);
ALTER TABLE INVENTORY_RESERVATIONS      ADD CONSTRAINT pk_inventory_reservations PRIMARY KEY (reservation_id);
ALTER TABLE PICK_TASKS                  ADD CONSTRAINT pk_pick_tasks PRIMARY KEY (pick_task_id);

ALTER TABLE CARRIERS                    ADD CONSTRAINT pk_carriers PRIMARY KEY (carrier_id);
ALTER TABLE VEHICLES                    ADD CONSTRAINT pk_vehicles PRIMARY KEY (vehicle_id);
ALTER TABLE DRIVERS                     ADD CONSTRAINT pk_drivers PRIMARY KEY (driver_id);
ALTER TABLE DELIVERY_ROUTES             ADD CONSTRAINT pk_delivery_routes PRIMARY KEY (route_id);
ALTER TABLE ROUTE_STOPS                 ADD CONSTRAINT pk_route_stops PRIMARY KEY (route_id, stop_sequence);
ALTER TABLE SHIPMENTS                   ADD CONSTRAINT pk_shipments PRIMARY KEY (shipment_id);
ALTER TABLE SHIPMENT_ITEMS              ADD CONSTRAINT pk_shipment_items PRIMARY KEY (shipment_id, item_line_number);
ALTER TABLE DELIVERY_SCHEDULES          ADD CONSTRAINT pk_delivery_schedules PRIMARY KEY (schedule_id);
ALTER TABLE DELIVERY_ATTEMPTS           ADD CONSTRAINT pk_delivery_attempts PRIMARY KEY (attempt_id);
ALTER TABLE PROOF_OF_DELIVERY           ADD CONSTRAINT pk_proof_of_delivery PRIMARY KEY (pod_id);

ALTER TABLE TRACKING_EVENTS             ADD CONSTRAINT pk_tracking_events PRIMARY KEY (tracking_event_id);
ALTER TABLE SHIPMENT_LOCATION_UPDATES   ADD CONSTRAINT pk_shipment_loc_updates PRIMARY KEY (location_update_id);
ALTER TABLE DELIVERY_EXCEPTIONS         ADD CONSTRAINT pk_delivery_exceptions PRIMARY KEY (exception_id);

ALTER TABLE ALERT_RULES                 ADD CONSTRAINT pk_alert_rules PRIMARY KEY (alert_rule_id);
ALTER TABLE SYSTEM_ALERTS               ADD CONSTRAINT pk_system_alerts PRIMARY KEY (alert_id);
ALTER TABLE NOTIFICATION_DISPATCHES     ADD CONSTRAINT pk_notification_dispatches PRIMARY KEY (dispatch_id);

ALTER TABLE SYSTEM_USERS                ADD CONSTRAINT pk_system_users PRIMARY KEY (user_id);
ALTER TABLE ROLES                       ADD CONSTRAINT pk_roles PRIMARY KEY (role_id);
ALTER TABLE PERMISSIONS                 ADD CONSTRAINT pk_permissions PRIMARY KEY (permission_id);
ALTER TABLE ROLE_PERMISSIONS            ADD CONSTRAINT pk_role_permissions PRIMARY KEY (role_id, permission_id);
ALTER TABLE USER_ROLES                  ADD CONSTRAINT pk_user_roles PRIMARY KEY (user_role_id);
ALTER TABLE AUDIT_LOGS                  ADD CONSTRAINT pk_audit_logs PRIMARY KEY (audit_id);

-- ============================================================================
-- 2. UNIQUE CONSTRAINTS
-- ============================================================================

ALTER TABLE WAREHOUSES              ADD CONSTRAINT uq_warehouses_code UNIQUE (warehouse_code);
ALTER TABLE WAREHOUSE_ZONES         ADD CONSTRAINT uq_wh_zones_wh_code UNIQUE (warehouse_id, zone_code);
ALTER TABLE LOCATION_TYPES          ADD CONSTRAINT uq_location_types_name UNIQUE (type_name);
ALTER TABLE STORAGE_LOCATIONS       ADD CONSTRAINT uq_storage_loc_zone_code UNIQUE (zone_id, location_code);
ALTER TABLE EMPLOYEES               ADD CONSTRAINT uq_employees_number UNIQUE (employee_number);
ALTER TABLE EMPLOYEES               ADD CONSTRAINT uq_employees_email UNIQUE (email);

ALTER TABLE PRODUCT_CATEGORIES      ADD CONSTRAINT uq_product_cat_name UNIQUE (category_name);
ALTER TABLE UNITS_OF_MEASURE        ADD CONSTRAINT uq_uom_code UNIQUE (uom_code);
ALTER TABLE PRODUCTS                ADD CONSTRAINT uq_products_sku UNIQUE (sku);
ALTER TABLE PRODUCT_UOM_CONVERSIONS ADD CONSTRAINT uq_prod_uom_conv UNIQUE (product_id, from_uom_id, to_uom_id);

ALTER TABLE INVENTORY_LOTS          ADD CONSTRAINT uq_inv_lots_prod_lot UNIQUE (product_id, lot_number);

ALTER TABLE SUPPLIERS               ADD CONSTRAINT uq_suppliers_code UNIQUE (supplier_code);
ALTER TABLE SUPPLIER_PRODUCTS       ADD CONSTRAINT uq_supplier_products UNIQUE (supplier_id, product_id);
ALTER TABLE PURCHASE_ORDERS         ADD CONSTRAINT uq_purchase_orders_num UNIQUE (po_number);
ALTER TABLE GOODS_RECEIPTS          ADD CONSTRAINT uq_goods_receipts_num UNIQUE (receipt_number);

ALTER TABLE CUSTOMERS               ADD CONSTRAINT uq_customers_code UNIQUE (customer_code);
ALTER TABLE SALES_ORDERS            ADD CONSTRAINT uq_sales_orders_num UNIQUE (order_number);

ALTER TABLE CARRIERS                ADD CONSTRAINT uq_carriers_name UNIQUE (carrier_name);
ALTER TABLE VEHICLES                ADD CONSTRAINT uq_vehicles_plate UNIQUE (plate_number);
ALTER TABLE DRIVERS                 ADD CONSTRAINT uq_drivers_license UNIQUE (license_number);
ALTER TABLE DRIVERS                 ADD CONSTRAINT uq_drivers_emp_id UNIQUE (employee_id);
ALTER TABLE DELIVERY_ROUTES         ADD CONSTRAINT uq_delivery_routes_name UNIQUE (route_name);
ALTER TABLE SHIPMENTS               ADD CONSTRAINT uq_shipments_number UNIQUE (shipment_number);
ALTER TABLE SHIPMENTS               ADD CONSTRAINT uq_shipments_tracking UNIQUE (tracking_number);
ALTER TABLE PROOF_OF_DELIVERY       ADD CONSTRAINT uq_pod_shipment UNIQUE (shipment_id);

ALTER TABLE ALERT_RULES             ADD CONSTRAINT uq_alert_rules_name UNIQUE (rule_name);

ALTER TABLE SYSTEM_USERS            ADD CONSTRAINT uq_sys_users_username UNIQUE (username);
ALTER TABLE SYSTEM_USERS            ADD CONSTRAINT uq_sys_users_email UNIQUE (email);
ALTER TABLE SYSTEM_USERS            ADD CONSTRAINT uq_sys_users_emp_id UNIQUE (employee_id);
ALTER TABLE ROLES                   ADD CONSTRAINT uq_roles_name UNIQUE (role_name);
ALTER TABLE PERMISSIONS             ADD CONSTRAINT uq_permissions_code UNIQUE (permission_code);

-- ============================================================================
-- 3. FOREIGN KEY CONSTRAINTS (Referential Integrity)
-- ============================================================================

-- Module A
ALTER TABLE WAREHOUSE_ZONES
    ADD CONSTRAINT fk_wh_zones_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);

ALTER TABLE STORAGE_LOCATIONS
    ADD CONSTRAINT fk_storage_loc_zone FOREIGN KEY (zone_id) REFERENCES WAREHOUSE_ZONES(zone_id);
ALTER TABLE STORAGE_LOCATIONS
    ADD CONSTRAINT fk_storage_loc_type FOREIGN KEY (location_type_id) REFERENCES LOCATION_TYPES(location_type_id);

ALTER TABLE WAREHOUSE_STAFF_ASSIGNMENTS
    ADD CONSTRAINT fk_wh_staff_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE WAREHOUSE_STAFF_ASSIGNMENTS
    ADD CONSTRAINT fk_wh_staff_employee FOREIGN KEY (employee_id) REFERENCES EMPLOYEES(employee_id);

-- Module B
ALTER TABLE PRODUCT_CATEGORIES
    ADD CONSTRAINT fk_prod_cat_parent FOREIGN KEY (parent_category_id) REFERENCES PRODUCT_CATEGORIES(category_id);

ALTER TABLE PRODUCTS
    ADD CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES PRODUCT_CATEGORIES(category_id);
ALTER TABLE PRODUCTS
    ADD CONSTRAINT fk_products_base_uom FOREIGN KEY (base_uom_id) REFERENCES UNITS_OF_MEASURE(uom_id);

ALTER TABLE PRODUCT_UOM_CONVERSIONS
    ADD CONSTRAINT fk_uom_conv_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE PRODUCT_UOM_CONVERSIONS
    ADD CONSTRAINT fk_uom_conv_from FOREIGN KEY (from_uom_id) REFERENCES UNITS_OF_MEASURE(uom_id);
ALTER TABLE PRODUCT_UOM_CONVERSIONS
    ADD CONSTRAINT fk_uom_conv_to FOREIGN KEY (to_uom_id) REFERENCES UNITS_OF_MEASURE(uom_id);

-- Module C
ALTER TABLE INVENTORY_LOTS
    ADD CONSTRAINT fk_inv_lots_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);

ALTER TABLE INVENTORY_BALANCES
    ADD CONSTRAINT fk_inv_bal_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE INVENTORY_BALANCES
    ADD CONSTRAINT fk_inv_bal_location FOREIGN KEY (location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE INVENTORY_BALANCES
    ADD CONSTRAINT fk_inv_bal_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);

ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_location FOREIGN KEY (location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_employee FOREIGN KEY (performed_by) REFERENCES EMPLOYEES(employee_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_grn FOREIGN KEY (goods_receipt_id) REFERENCES GOODS_RECEIPTS(goods_receipt_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_adj FOREIGN KEY (adjustment_id) REFERENCES STOCK_ADJUSTMENTS(adjustment_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_transfer FOREIGN KEY (transfer_id) REFERENCES STOCK_TRANSFERS(transfer_id);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT fk_inv_tx_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id);

ALTER TABLE STOCK_ADJUSTMENTS
    ADD CONSTRAINT fk_stk_adj_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE STOCK_ADJUSTMENTS
    ADD CONSTRAINT fk_stk_adj_created_by FOREIGN KEY (created_by) REFERENCES EMPLOYEES(employee_id);
ALTER TABLE STOCK_ADJUSTMENTS
    ADD CONSTRAINT fk_stk_adj_approved_by FOREIGN KEY (approved_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE STOCK_ADJUSTMENT_LINES
    ADD CONSTRAINT fk_stk_adj_lines_hdr FOREIGN KEY (adjustment_id) REFERENCES STOCK_ADJUSTMENTS(adjustment_id) ON DELETE CASCADE;
ALTER TABLE STOCK_ADJUSTMENT_LINES
    ADD CONSTRAINT fk_stk_adj_lines_prod FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE STOCK_ADJUSTMENT_LINES
    ADD CONSTRAINT fk_stk_adj_lines_loc FOREIGN KEY (location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE STOCK_ADJUSTMENT_LINES
    ADD CONSTRAINT fk_stk_adj_lines_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);

ALTER TABLE STOCK_TRANSFERS
    ADD CONSTRAINT fk_stk_trf_src_wh FOREIGN KEY (source_warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE STOCK_TRANSFERS
    ADD CONSTRAINT fk_stk_trf_dst_wh FOREIGN KEY (destination_warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE STOCK_TRANSFERS
    ADD CONSTRAINT fk_stk_trf_req_by FOREIGN KEY (requested_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT fk_stk_trf_lines_hdr FOREIGN KEY (transfer_id) REFERENCES STOCK_TRANSFERS(transfer_id) ON DELETE CASCADE;
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT fk_stk_trf_lines_prod FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT fk_stk_trf_lines_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT fk_stk_trf_lines_src_loc FOREIGN KEY (source_location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT fk_stk_trf_lines_dst_loc FOREIGN KEY (destination_location_id) REFERENCES STORAGE_LOCATIONS(location_id);

ALTER TABLE CYCLE_COUNTS
    ADD CONSTRAINT fk_cyc_cnt_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE CYCLE_COUNTS
    ADD CONSTRAINT fk_cyc_cnt_conducted_by FOREIGN KEY (conducted_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT fk_cyc_cnt_lines_hdr FOREIGN KEY (cycle_count_id) REFERENCES CYCLE_COUNTS(cycle_count_id) ON DELETE CASCADE;
ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT fk_cyc_cnt_lines_prod FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT fk_cyc_cnt_lines_loc FOREIGN KEY (location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT fk_cyc_cnt_lines_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);

-- Module D
ALTER TABLE SUPPLIER_PRODUCTS
    ADD CONSTRAINT fk_sup_prod_supplier FOREIGN KEY (supplier_id) REFERENCES SUPPLIERS(supplier_id);
ALTER TABLE SUPPLIER_PRODUCTS
    ADD CONSTRAINT fk_sup_prod_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);

ALTER TABLE PURCHASE_REQUISITIONS
    ADD CONSTRAINT fk_pr_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE PURCHASE_REQUISITIONS
    ADD CONSTRAINT fk_pr_requested_by FOREIGN KEY (requested_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE PURCHASE_REQUISITION_LINES
    ADD CONSTRAINT fk_pr_lines_hdr FOREIGN KEY (requisition_id) REFERENCES PURCHASE_REQUISITIONS(requisition_id) ON DELETE CASCADE;
ALTER TABLE PURCHASE_REQUISITION_LINES
    ADD CONSTRAINT fk_pr_lines_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);

ALTER TABLE PURCHASE_ORDERS
    ADD CONSTRAINT fk_po_supplier FOREIGN KEY (supplier_id) REFERENCES SUPPLIERS(supplier_id);
ALTER TABLE PURCHASE_ORDERS
    ADD CONSTRAINT fk_po_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE PURCHASE_ORDERS
    ADD CONSTRAINT fk_po_created_by FOREIGN KEY (created_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE PURCHASE_ORDER_LINES
    ADD CONSTRAINT fk_po_lines_hdr FOREIGN KEY (purchase_order_id) REFERENCES PURCHASE_ORDERS(purchase_order_id) ON DELETE CASCADE;
ALTER TABLE PURCHASE_ORDER_LINES
    ADD CONSTRAINT fk_po_lines_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);
ALTER TABLE PURCHASE_ORDER_LINES
    ADD CONSTRAINT fk_po_lines_pr_line FOREIGN KEY (requisition_id, requisition_line_number)
    REFERENCES PURCHASE_REQUISITION_LINES(requisition_id, line_number);

ALTER TABLE GOODS_RECEIPTS
    ADD CONSTRAINT fk_grn_po FOREIGN KEY (purchase_order_id) REFERENCES PURCHASE_ORDERS(purchase_order_id);
ALTER TABLE GOODS_RECEIPTS
    ADD CONSTRAINT fk_grn_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE GOODS_RECEIPTS
    ADD CONSTRAINT fk_grn_received_by FOREIGN KEY (received_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE GOODS_RECEIPT_LINES
    ADD CONSTRAINT fk_grn_lines_hdr FOREIGN KEY (goods_receipt_id) REFERENCES GOODS_RECEIPTS(goods_receipt_id) ON DELETE CASCADE;
ALTER TABLE GOODS_RECEIPT_LINES
    ADD CONSTRAINT fk_grn_lines_po_line FOREIGN KEY (purchase_order_id, po_line_number)
    REFERENCES PURCHASE_ORDER_LINES(purchase_order_id, line_number);
ALTER TABLE GOODS_RECEIPT_LINES
    ADD CONSTRAINT fk_grn_lines_dest_loc FOREIGN KEY (destination_location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE GOODS_RECEIPT_LINES
    ADD CONSTRAINT fk_grn_lines_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);

-- Module E
ALTER TABLE CUSTOMER_ADDRESSES
    ADD CONSTRAINT fk_cust_addr_customer FOREIGN KEY (customer_id) REFERENCES CUSTOMERS(customer_id) ON DELETE CASCADE;

ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT fk_so_customer FOREIGN KEY (customer_id) REFERENCES CUSTOMERS(customer_id);
ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT fk_so_ship_addr FOREIGN KEY (shipping_address_id) REFERENCES CUSTOMER_ADDRESSES(address_id);
ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT fk_so_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT fk_so_created_by FOREIGN KEY (created_by) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE SALES_ORDER_LINES
    ADD CONSTRAINT fk_so_lines_hdr FOREIGN KEY (sales_order_id) REFERENCES SALES_ORDERS(sales_order_id) ON DELETE CASCADE;
ALTER TABLE SALES_ORDER_LINES
    ADD CONSTRAINT fk_so_lines_product FOREIGN KEY (product_id) REFERENCES PRODUCTS(product_id);

ALTER TABLE ORDER_STATUS_HISTORY
    ADD CONSTRAINT fk_ord_hist_so FOREIGN KEY (sales_order_id) REFERENCES SALES_ORDERS(sales_order_id) ON DELETE CASCADE;
ALTER TABLE ORDER_STATUS_HISTORY
    ADD CONSTRAINT fk_ord_hist_user FOREIGN KEY (changed_by) REFERENCES SYSTEM_USERS(user_id);

ALTER TABLE INVENTORY_RESERVATIONS
    ADD CONSTRAINT fk_inv_res_so_line FOREIGN KEY (sales_order_id, order_line_number)
    REFERENCES SALES_ORDER_LINES(sales_order_id, line_number);
ALTER TABLE INVENTORY_RESERVATIONS
    ADD CONSTRAINT fk_inv_res_balance FOREIGN KEY (balance_id) REFERENCES INVENTORY_BALANCES(balance_id);

ALTER TABLE PICK_TASKS
    ADD CONSTRAINT fk_pick_so_line FOREIGN KEY (sales_order_id, order_line_number)
    REFERENCES SALES_ORDER_LINES(sales_order_id, line_number);
ALTER TABLE PICK_TASKS
    ADD CONSTRAINT fk_pick_src_loc FOREIGN KEY (source_location_id) REFERENCES STORAGE_LOCATIONS(location_id);
ALTER TABLE PICK_TASKS
    ADD CONSTRAINT fk_pick_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);
ALTER TABLE PICK_TASKS
    ADD CONSTRAINT fk_pick_assigned_to FOREIGN KEY (assigned_to) REFERENCES EMPLOYEES(employee_id);

-- Module F
ALTER TABLE VEHICLES
    ADD CONSTRAINT fk_vehicles_carrier FOREIGN KEY (carrier_id) REFERENCES CARRIERS(carrier_id);

ALTER TABLE DRIVERS
    ADD CONSTRAINT fk_drivers_employee FOREIGN KEY (employee_id) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE ROUTE_STOPS
    ADD CONSTRAINT fk_route_stops_route FOREIGN KEY (route_id) REFERENCES DELIVERY_ROUTES(route_id) ON DELETE CASCADE;
ALTER TABLE ROUTE_STOPS
    ADD CONSTRAINT fk_route_stops_addr FOREIGN KEY (customer_address_id) REFERENCES CUSTOMER_ADDRESSES(address_id);

ALTER TABLE SHIPMENTS
    ADD CONSTRAINT fk_shipments_so FOREIGN KEY (sales_order_id) REFERENCES SALES_ORDERS(sales_order_id);
ALTER TABLE SHIPMENTS
    ADD CONSTRAINT fk_shipments_warehouse FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);
ALTER TABLE SHIPMENTS
    ADD CONSTRAINT fk_shipments_carrier FOREIGN KEY (carrier_id) REFERENCES CARRIERS(carrier_id);
ALTER TABLE SHIPMENTS
    ADD CONSTRAINT fk_shipments_route FOREIGN KEY (route_id) REFERENCES DELIVERY_ROUTES(route_id);
ALTER TABLE SHIPMENTS
    ADD CONSTRAINT fk_shipments_driver FOREIGN KEY (driver_id) REFERENCES DRIVERS(driver_id);
ALTER TABLE SHIPMENTS
    ADD CONSTRAINT fk_shipments_vehicle FOREIGN KEY (vehicle_id) REFERENCES VEHICLES(vehicle_id);

ALTER TABLE SHIPMENT_ITEMS
    ADD CONSTRAINT fk_shp_items_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id) ON DELETE CASCADE;
ALTER TABLE SHIPMENT_ITEMS
    ADD CONSTRAINT fk_shp_items_so_line FOREIGN KEY (sales_order_id, order_line_number)
    REFERENCES SALES_ORDER_LINES(sales_order_id, line_number);
ALTER TABLE SHIPMENT_ITEMS
    ADD CONSTRAINT fk_shp_items_lot FOREIGN KEY (lot_id) REFERENCES INVENTORY_LOTS(lot_id);

ALTER TABLE DELIVERY_SCHEDULES
    ADD CONSTRAINT fk_del_sched_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id) ON DELETE CASCADE;

ALTER TABLE DELIVERY_ATTEMPTS
    ADD CONSTRAINT fk_del_att_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id) ON DELETE CASCADE;
ALTER TABLE DELIVERY_ATTEMPTS
    ADD CONSTRAINT fk_del_att_driver FOREIGN KEY (driver_id) REFERENCES DRIVERS(driver_id);

ALTER TABLE PROOF_OF_DELIVERY
    ADD CONSTRAINT fk_pod_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id);

-- Module G
ALTER TABLE TRACKING_EVENTS
    ADD CONSTRAINT fk_trk_evt_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id) ON DELETE CASCADE;
ALTER TABLE TRACKING_EVENTS
    ADD CONSTRAINT fk_trk_evt_user FOREIGN KEY (recorded_by) REFERENCES SYSTEM_USERS(user_id);

ALTER TABLE SHIPMENT_LOCATION_UPDATES
    ADD CONSTRAINT fk_shp_loc_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id) ON DELETE CASCADE;

ALTER TABLE DELIVERY_EXCEPTIONS
    ADD CONSTRAINT fk_del_exc_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id) ON DELETE CASCADE;
ALTER TABLE DELIVERY_EXCEPTIONS
    ADD CONSTRAINT fk_del_exc_user FOREIGN KEY (reported_by) REFERENCES SYSTEM_USERS(user_id);

-- Module H
ALTER TABLE SYSTEM_ALERTS
    ADD CONSTRAINT fk_sys_alerts_rule FOREIGN KEY (alert_rule_id) REFERENCES ALERT_RULES(alert_rule_id);
ALTER TABLE SYSTEM_ALERTS
    ADD CONSTRAINT fk_sys_alerts_balance FOREIGN KEY (balance_id) REFERENCES INVENTORY_BALANCES(balance_id);
ALTER TABLE SYSTEM_ALERTS
    ADD CONSTRAINT fk_sys_alerts_shipment FOREIGN KEY (shipment_id) REFERENCES SHIPMENTS(shipment_id);
ALTER TABLE SYSTEM_ALERTS
    ADD CONSTRAINT fk_sys_alerts_resolved_by FOREIGN KEY (resolved_by) REFERENCES SYSTEM_USERS(user_id);

ALTER TABLE NOTIFICATION_DISPATCHES
    ADD CONSTRAINT fk_notif_disp_alert FOREIGN KEY (alert_id) REFERENCES SYSTEM_ALERTS(alert_id) ON DELETE CASCADE;
ALTER TABLE NOTIFICATION_DISPATCHES
    ADD CONSTRAINT fk_notif_disp_user FOREIGN KEY (recipient_user_id) REFERENCES SYSTEM_USERS(user_id);

-- Module I
ALTER TABLE SYSTEM_USERS
    ADD CONSTRAINT fk_sys_users_employee FOREIGN KEY (employee_id) REFERENCES EMPLOYEES(employee_id);

ALTER TABLE ROLE_PERMISSIONS
    ADD CONSTRAINT fk_role_perm_role FOREIGN KEY (role_id) REFERENCES ROLES(role_id) ON DELETE CASCADE;
ALTER TABLE ROLE_PERMISSIONS
    ADD CONSTRAINT fk_role_perm_perm FOREIGN KEY (permission_id) REFERENCES PERMISSIONS(permission_id) ON DELETE CASCADE;

ALTER TABLE USER_ROLES
    ADD CONSTRAINT fk_user_roles_user FOREIGN KEY (user_id) REFERENCES SYSTEM_USERS(user_id) ON DELETE CASCADE;
ALTER TABLE USER_ROLES
    ADD CONSTRAINT fk_user_roles_role FOREIGN KEY (role_id) REFERENCES ROLES(role_id);
ALTER TABLE USER_ROLES
    ADD CONSTRAINT fk_user_roles_wh FOREIGN KEY (warehouse_id) REFERENCES WAREHOUSES(warehouse_id);

ALTER TABLE AUDIT_LOGS
    ADD CONSTRAINT fk_audit_logs_user FOREIGN KEY (user_id) REFERENCES SYSTEM_USERS(user_id);

-- ============================================================================
-- 4. CHECK CONSTRAINTS (Business Rules & Data Domain Validation)
-- ============================================================================

ALTER TABLE WAREHOUSES
    ADD CONSTRAINT ck_wh_capacity CHECK (total_capacity > 0);
ALTER TABLE WAREHOUSES
    ADD CONSTRAINT ck_wh_status CHECK (warehouse_status IN ('ACTIVE','INACTIVE','MAINTENANCE'));

ALTER TABLE WAREHOUSE_ZONES
    ADD CONSTRAINT ck_zone_type CHECK (zone_type IN ('RECEIVING','STORAGE','COLD','HAZMAT','PICKING','SHIPPING'));
ALTER TABLE WAREHOUSE_ZONES
    ADD CONSTRAINT ck_zone_capacity CHECK (zone_capacity > 0);
ALTER TABLE WAREHOUSE_ZONES
    ADD CONSTRAINT ck_zone_status CHECK (zone_status IN ('ACTIVE','INACTIVE','FULL'));

ALTER TABLE LOCATION_TYPES
    ADD CONSTRAINT ck_loc_type_active CHECK (is_active IN ('Y','N'));

ALTER TABLE STORAGE_LOCATIONS
    ADD CONSTRAINT ck_storage_loc_cap CHECK (capacity > 0);
ALTER TABLE STORAGE_LOCATIONS
    ADD CONSTRAINT ck_storage_loc_status CHECK (location_status IN ('AVAILABLE','OCCUPIED','BLOCKED','MAINTENANCE'));

ALTER TABLE EMPLOYEES
    ADD CONSTRAINT ck_emp_status CHECK (employment_status IN ('ACTIVE','ON_LEAVE','TERMINATED'));

ALTER TABLE WAREHOUSE_STAFF_ASSIGNMENTS
    ADD CONSTRAINT ck_wh_staff_dates CHECK (end_date IS NULL OR end_date >= start_date);
ALTER TABLE WAREHOUSE_STAFF_ASSIGNMENTS
    ADD CONSTRAINT ck_wh_staff_primary CHECK (is_primary IN ('Y','N'));

ALTER TABLE PRODUCT_CATEGORIES
    ADD CONSTRAINT ck_prod_cat_active CHECK (is_active IN ('Y','N'));

ALTER TABLE UNITS_OF_MEASURE
    ADD CONSTRAINT ck_uom_type CHECK (uom_type IN ('COUNT','WEIGHT','VOLUME','LENGTH'));

ALTER TABLE PRODUCTS
    ADD CONSTRAINT ck_prod_reorder_lvl CHECK (reorder_level >= 0);
ALTER TABLE PRODUCTS
    ADD CONSTRAINT ck_prod_reorder_qty CHECK (reorder_quantity >= 0);
ALTER TABLE PRODUCTS
    ADD CONSTRAINT ck_prod_track_lot CHECK (track_lot IN ('Y','N'));
ALTER TABLE PRODUCTS
    ADD CONSTRAINT ck_prod_track_exp CHECK (track_expiry IN ('Y','N'));
ALTER TABLE PRODUCTS
    ADD CONSTRAINT ck_prod_status CHECK (product_status IN ('ACTIVE','DISCONTINUED','HOLD'));

ALTER TABLE PRODUCT_UOM_CONVERSIONS
    ADD CONSTRAINT ck_uom_conv_factor CHECK (conversion_factor > 0);
ALTER TABLE PRODUCT_UOM_CONVERSIONS
    ADD CONSTRAINT ck_uom_conv_diff_units CHECK (from_uom_id <> to_uom_id);

ALTER TABLE INVENTORY_LOTS
    ADD CONSTRAINT ck_inv_lot_dates CHECK (expiry_date IS NULL OR manufacture_date IS NULL OR expiry_date >= manufacture_date);
ALTER TABLE INVENTORY_LOTS
    ADD CONSTRAINT ck_inv_lot_status CHECK (lot_status IN ('ACTIVE','QUARANTINE','EXPIRED','DEPLETED'));

ALTER TABLE INVENTORY_BALANCES
    ADD CONSTRAINT ck_inv_bal_on_hand CHECK (quantity_on_hand >= 0);
ALTER TABLE INVENTORY_BALANCES
    ADD CONSTRAINT ck_inv_bal_reserved CHECK (quantity_reserved >= 0 AND quantity_reserved <= quantity_on_hand);

ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT ck_inv_tx_type CHECK (transaction_type IN ('RECEIPT','SHIPMENT','ADJUSTMENT','TRANSFER_IN','TRANSFER_OUT','CYCLE_COUNT'));
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT ck_inv_tx_qty CHECK (quantity_change <> 0);
ALTER TABLE INVENTORY_TRANSACTIONS
    ADD CONSTRAINT ck_inv_tx_single_source CHECK (
        (CASE WHEN goods_receipt_id IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN adjustment_id    IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN transfer_id      IS NOT NULL THEN 1 ELSE 0 END +
         CASE WHEN shipment_id      IS NOT NULL THEN 1 ELSE 0 END) = 1
    );

ALTER TABLE STOCK_ADJUSTMENTS
    ADD CONSTRAINT ck_stk_adj_status CHECK (adjustment_status IN ('DRAFT','APPROVED','POSTED','CANCELLED'));
ALTER TABLE STOCK_ADJUSTMENT_LINES
    ADD CONSTRAINT ck_stk_adj_line_num CHECK (line_number >= 1);
ALTER TABLE STOCK_ADJUSTMENT_LINES
    ADD CONSTRAINT ck_stk_adj_line_qty CHECK (quantity_adjusted <> 0);

ALTER TABLE STOCK_TRANSFERS
    ADD CONSTRAINT ck_stk_trf_status CHECK (transfer_status IN ('PENDING','IN_TRANSIT','COMPLETED','CANCELLED'));
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT ck_stk_trf_line_num CHECK (line_number >= 1);
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT ck_stk_trf_line_qty CHECK (quantity_transferred > 0);
ALTER TABLE STOCK_TRANSFER_LINES
    ADD CONSTRAINT ck_stk_trf_diff_loc CHECK (source_location_id <> destination_location_id);

ALTER TABLE CYCLE_COUNTS
    ADD CONSTRAINT ck_cyc_cnt_status CHECK (count_status IN ('OPEN','IN_PROGRESS','COMPLETED','RECONCILED'));
ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT ck_cyc_cnt_line_num CHECK (line_number >= 1);
ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT ck_cyc_cnt_exp_qty CHECK (expected_quantity >= 0);
ALTER TABLE CYCLE_COUNT_LINES
    ADD CONSTRAINT ck_cyc_cnt_cnt_qty CHECK (counted_quantity >= 0);

ALTER TABLE SUPPLIERS
    ADD CONSTRAINT ck_suppliers_status CHECK (supplier_status IN ('ACTIVE','INACTIVE','BLACKLISTED'));
ALTER TABLE SUPPLIER_PRODUCTS
    ADD CONSTRAINT ck_sup_prod_price CHECK (unit_price >= 0);
ALTER TABLE SUPPLIER_PRODUCTS
    ADD CONSTRAINT ck_sup_prod_lead CHECK (lead_time_days >= 0);
ALTER TABLE SUPPLIER_PRODUCTS
    ADD CONSTRAINT ck_sup_prod_pref CHECK (is_preferred IN ('Y','N'));

ALTER TABLE PURCHASE_REQUISITIONS
    ADD CONSTRAINT ck_pr_status CHECK (requisition_status IN ('DRAFT','SUBMITTED','APPROVED','ORDERED','REJECTED'));
ALTER TABLE PURCHASE_REQUISITIONS
    ADD CONSTRAINT ck_pr_priority CHECK (priority IN ('LOW','MEDIUM','HIGH','URGENT'));
ALTER TABLE PURCHASE_REQUISITION_LINES
    ADD CONSTRAINT ck_pr_line_num CHECK (line_number >= 1);
ALTER TABLE PURCHASE_REQUISITION_LINES
    ADD CONSTRAINT ck_pr_line_qty CHECK (requested_quantity > 0);

ALTER TABLE PURCHASE_ORDERS
    ADD CONSTRAINT ck_po_dates CHECK (expected_delivery_date IS NULL OR expected_delivery_date >= order_date);
ALTER TABLE PURCHASE_ORDERS
    ADD CONSTRAINT ck_po_status CHECK (po_status IN ('DRAFT','OPEN','PARTIALLY_RECEIVED','RECEIVED','CANCELLED'));
ALTER TABLE PURCHASE_ORDERS
    ADD CONSTRAINT ck_po_amount CHECK (total_amount >= 0);
ALTER TABLE PURCHASE_ORDER_LINES
    ADD CONSTRAINT ck_po_line_num CHECK (line_number >= 1);
ALTER TABLE PURCHASE_ORDER_LINES
    ADD CONSTRAINT ck_po_line_qty CHECK (ordered_quantity > 0);
ALTER TABLE PURCHASE_ORDER_LINES
    ADD CONSTRAINT ck_po_line_price CHECK (unit_price >= 0);

ALTER TABLE GOODS_RECEIPTS
    ADD CONSTRAINT ck_grn_status CHECK (receipt_status IN ('DRAFT','COMPLETED','CANCELLED'));
ALTER TABLE GOODS_RECEIPT_LINES
    ADD CONSTRAINT ck_grn_line_num CHECK (line_number >= 1);
ALTER TABLE GOODS_RECEIPT_LINES
    ADD CONSTRAINT ck_grn_line_qty CHECK (received_quantity > 0);

ALTER TABLE CUSTOMERS
    ADD CONSTRAINT ck_cust_type CHECK (customer_type IN ('RETAIL','WHOLESALE','DISTRIBUTOR','CORPORATE'));
ALTER TABLE CUSTOMERS
    ADD CONSTRAINT ck_cust_status CHECK (customer_status IN ('ACTIVE','INACTIVE','SUSPENDED'));
ALTER TABLE CUSTOMER_ADDRESSES
    ADD CONSTRAINT ck_cust_addr_type CHECK (address_type IN ('SHIPPING','BILLING','BOTH'));
ALTER TABLE CUSTOMER_ADDRESSES
    ADD CONSTRAINT ck_cust_addr_def CHECK (is_default IN ('Y','N'));

ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT ck_so_status CHECK (order_status IN ('PENDING','CONFIRMED','ALLOCATED','PICKING','SHIPPED','DELIVERED','CANCELLED'));
ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT ck_so_pay_status CHECK (payment_status IN ('UNPAID','PARTIAL','PAID','COD'));
ALTER TABLE SALES_ORDERS
    ADD CONSTRAINT ck_so_amount CHECK (total_amount >= 0);
ALTER TABLE SALES_ORDER_LINES
    ADD CONSTRAINT ck_so_line_num CHECK (line_number >= 1);
ALTER TABLE SALES_ORDER_LINES
    ADD CONSTRAINT ck_so_line_qty CHECK (ordered_quantity > 0);
ALTER TABLE SALES_ORDER_LINES
    ADD CONSTRAINT ck_so_line_price CHECK (unit_price >= 0);
ALTER TABLE SALES_ORDER_LINES
    ADD CONSTRAINT ck_so_line_status CHECK (line_status IN ('OPEN','RESERVED','PICKED','SHIPPED','CANCELLED'));

ALTER TABLE INVENTORY_RESERVATIONS
    ADD CONSTRAINT ck_inv_res_qty CHECK (reserved_quantity > 0);
ALTER TABLE INVENTORY_RESERVATIONS
    ADD CONSTRAINT ck_inv_res_status CHECK (reservation_status IN ('ACTIVE','PICKED','RELEASED','CANCELLED'));

ALTER TABLE PICK_TASKS
    ADD CONSTRAINT ck_pick_to_pick CHECK (quantity_to_pick > 0);
ALTER TABLE PICK_TASKS
    ADD CONSTRAINT ck_pick_picked CHECK (quantity_picked >= 0);
ALTER TABLE PICK_TASKS
    ADD CONSTRAINT ck_pick_status CHECK (pick_status IN ('PENDING','IN_PROGRESS','COMPLETED','SHORT_PICKED','CANCELLED'));

ALTER TABLE CARRIERS
    ADD CONSTRAINT ck_carriers_status CHECK (carrier_status IN ('ACTIVE','INACTIVE','SUSPENDED'));
ALTER TABLE VEHICLES
    ADD CONSTRAINT ck_vehicles_type CHECK (vehicle_type IN ('VAN','BOX_TRUCK','SEMI_TRAILER','REFRIGERATED','MOTORCYCLE'));
ALTER TABLE VEHICLES
    ADD CONSTRAINT ck_vehicles_cap CHECK (max_capacity > 0);
ALTER TABLE VEHICLES
    ADD CONSTRAINT ck_vehicles_status CHECK (vehicle_status IN ('AVAILABLE','IN_USE','MAINTENANCE','RETIRED'));
ALTER TABLE DRIVERS
    ADD CONSTRAINT ck_drivers_type CHECK (driver_type IN ('INTERNAL','CONTRACTOR','CARRIER'));
ALTER TABLE DRIVERS
    ADD CONSTRAINT ck_drivers_status CHECK (driver_status IN ('ACTIVE','ON_DUTY','OFF_DUTY','SUSPENDED'));
ALTER TABLE DELIVERY_ROUTES
    ADD CONSTRAINT ck_routes_dist CHECK (estimated_distance >= 0);
ALTER TABLE DELIVERY_ROUTES
    ADD CONSTRAINT ck_routes_dur CHECK (estimated_duration_minutes > 0);
ALTER TABLE DELIVERY_ROUTES
    ADD CONSTRAINT ck_routes_status CHECK (route_status IN ('ACTIVE','INACTIVE','ARCHIVED'));
ALTER TABLE ROUTE_STOPS
    ADD CONSTRAINT ck_route_stops_seq CHECK (stop_sequence >= 1);
ALTER TABLE ROUTE_STOPS
    ADD CONSTRAINT ck_route_stops_offset CHECK (estimated_arrival_offset_min IS NULL OR estimated_arrival_offset_min >= 0);

ALTER TABLE SHIPMENTS
    ADD CONSTRAINT ck_shipments_status CHECK (shipment_status IN ('PREPARING','DISPATCHED','IN_TRANSIT','OUT_FOR_DELIVERY','DELIVERED','FAILED','RETURNED'));
ALTER TABLE SHIPMENT_ITEMS
    ADD CONSTRAINT ck_shp_items_num CHECK (item_line_number >= 1);
ALTER TABLE SHIPMENT_ITEMS
    ADD CONSTRAINT ck_shp_items_qty CHECK (shipped_quantity > 0);

ALTER TABLE DELIVERY_SCHEDULES
    ADD CONSTRAINT ck_del_sched_dates CHECK (expected_delivery_at >= planned_dispatch_at);
ALTER TABLE DELIVERY_SCHEDULES
    ADD CONSTRAINT ck_del_sched_status CHECK (schedule_status IN ('ACTIVE','REVISED','COMPLETED','DELAYED'));
ALTER TABLE DELIVERY_SCHEDULES
    ADD CONSTRAINT ck_del_sched_rev CHECK (revision_number >= 1);

ALTER TABLE DELIVERY_ATTEMPTS
    ADD CONSTRAINT ck_del_att_num CHECK (attempt_number >= 1);
ALTER TABLE DELIVERY_ATTEMPTS
    ADD CONSTRAINT ck_del_att_outcome CHECK (attempt_outcome IN ('SUCCEEDED','FAILED','RESCHEDULED'));

ALTER TABLE SHIPMENT_LOCATION_UPDATES
    ADD CONSTRAINT ck_shp_loc_lat CHECK (latitude IS NULL OR (latitude BETWEEN -90 AND 90));
ALTER TABLE SHIPMENT_LOCATION_UPDATES
    ADD CONSTRAINT ck_shp_loc_lon CHECK (longitude IS NULL OR (longitude BETWEEN -180 AND 180));
ALTER TABLE SHIPMENT_LOCATION_UPDATES
    ADD CONSTRAINT ck_shp_loc_src CHECK (data_source IN ('MANUAL','CARRIER_FEED','DRIVER_APP'));

ALTER TABLE DELIVERY_EXCEPTIONS
    ADD CONSTRAINT ck_del_exc_type CHECK (exception_type IN ('DELAY','DAMAGED','LOST','ADDRESS_ISSUE','FAILED_ATTEMPT','WEATHER'));
ALTER TABLE DELIVERY_EXCEPTIONS
    ADD CONSTRAINT ck_del_exc_status CHECK (resolution_status IN ('OPEN','INVESTIGATING','RESOLVED','ESCALATED'));

ALTER TABLE ALERT_RULES
    ADD CONSTRAINT ck_alert_rule_type CHECK (rule_type IN ('LOW_STOCK','EXPIRY_WARNING','SHIPMENT_DELAY','CAPACITY_THRESHOLD'));
ALTER TABLE ALERT_RULES
    ADD CONSTRAINT ck_alert_rule_sev CHECK (severity IN ('LOW','MEDIUM','HIGH','CRITICAL'));
ALTER TABLE ALERT_RULES
    ADD CONSTRAINT ck_alert_rule_active CHECK (is_active IN ('Y','N'));
ALTER TABLE SYSTEM_ALERTS
    ADD CONSTRAINT ck_sys_alert_sev CHECK (severity IN ('LOW','MEDIUM','HIGH','CRITICAL'));
ALTER TABLE SYSTEM_ALERTS
    ADD CONSTRAINT ck_sys_alert_status CHECK (alert_status IN ('OPEN','ACKNOWLEDGED','RESOLVED','DISMISSED'));
ALTER TABLE NOTIFICATION_DISPATCHES
    ADD CONSTRAINT ck_notif_channel CHECK (notification_channel IN ('EMAIL','SMS','IN_APP','WEBHOOK'));
ALTER TABLE NOTIFICATION_DISPATCHES
    ADD CONSTRAINT ck_notif_status CHECK (delivery_status IN ('PENDING','SENT','FAILED','BOUNCED'));

ALTER TABLE SYSTEM_USERS
    ADD CONSTRAINT ck_sys_users_status CHECK (account_status IN ('ACTIVE','LOCKED','SUSPENDED','DISABLED'));
ALTER TABLE ROLES
    ADD CONSTRAINT ck_roles_active CHECK (is_active IN ('Y','N'));
ALTER TABLE AUDIT_LOGS
    ADD CONSTRAINT ck_audit_action CHECK (action_type IN ('INSERT','UPDATE','DELETE','APPROVE','LOGIN','EXPORT'));
