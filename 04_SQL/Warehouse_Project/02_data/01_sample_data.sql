-- ============================================================================
-- WAREHOUSE & LOGISTICS MANAGEMENT SYSTEM (DBRS v1.0 - 3NF VERIFIED)
-- Target DBMS : Oracle Database 21c Express Edition (XE)
-- File        : 02_data/01_sample_data.sql
-- Description : Realistic, referentially consistent sample data across all modules
-- ============================================================================

SET DEFINE OFF;

-- ============================================================================
-- MODULE A: WAREHOUSE STRUCTURE
-- ============================================================================

INSERT INTO WAREHOUSES (warehouse_id, warehouse_code, warehouse_name, address, city, country, phone, email, total_capacity, warehouse_status)
VALUES (1, 'WH-CAI-01', 'Cairo Central Distribution Hub', '14 Industrial Zone, 10th of Ramadan Rd', 'Cairo', 'Egypt', '+20-2-2555-0101', 'cairo.hub@wms-logistics.eg', 50000.00, 'ACTIVE');

INSERT INTO WAREHOUSES (warehouse_id, warehouse_code, warehouse_name, address, city, country, phone, email, total_capacity, warehouse_status)
VALUES (2, 'WH-ALX-02', 'Alexandria Port Logistics Center', '88 Free Zone Highway, Amreya', 'Alexandria', 'Egypt', '+20-3-4555-0202', 'alex.port@wms-logistics.eg', 35000.00, 'ACTIVE');

INSERT INTO WAREHOUSE_ZONES (zone_id, warehouse_id, zone_code, zone_name, zone_type, description, zone_capacity, zone_status)
VALUES (1, 1, 'Z-RCV-01', 'Cairo Inbound Receiving Bay', 'RECEIVING', 'Dock unloading and QA staging', 5000.00, 'ACTIVE');

INSERT INTO WAREHOUSE_ZONES (zone_id, warehouse_id, zone_code, zone_name, zone_type, description, zone_capacity, zone_status)
VALUES (2, 1, 'Z-BLK-01', 'Cairo Main Bulk Storage', 'STORAGE', 'High-density pallet racking', 30000.00, 'ACTIVE');

INSERT INTO WAREHOUSE_ZONES (zone_id, warehouse_id, zone_code, zone_name, zone_type, description, zone_capacity, zone_status)
VALUES (3, 1, 'Z-CLD-01', 'Cairo Cold Chain Storage', 'COLD', 'Temperature controlled 2C to 8C', 10000.00, 'ACTIVE');

INSERT INTO WAREHOUSE_ZONES (zone_id, warehouse_id, zone_code, zone_name, zone_type, description, zone_capacity, zone_status)
VALUES (4, 2, 'Z-BLK-02', 'Alexandria Main Storage', 'STORAGE', 'Port transit bulk storage', 25000.00, 'ACTIVE');

INSERT INTO LOCATION_TYPES (location_type_id, type_name, description, is_active)
VALUES (1, 'PALLET_RACK', 'Standard heavy-duty industrial pallet rack slot', 'Y');

INSERT INTO LOCATION_TYPES (location_type_id, type_name, description, is_active)
VALUES (2, 'SHELF_BIN', 'Small-parts shelving bin for unit picking', 'Y');

INSERT INTO LOCATION_TYPES (location_type_id, type_name, description, is_active)
VALUES (3, 'COLD_BAY', 'Refrigerated pallet bay for perishable lots', 'Y');

INSERT INTO STORAGE_LOCATIONS (location_id, zone_id, location_type_id, location_code, aisle, rack, shelf, bin, capacity, location_status)
VALUES (1, 2, 1, 'A01-R01-S01-B01', 'A01', 'R01', 'S01', 'B01', 1000.00, 'OCCUPIED');

INSERT INTO STORAGE_LOCATIONS (location_id, zone_id, location_type_id, location_code, aisle, rack, shelf, bin, capacity, location_status)
VALUES (2, 2, 1, 'A01-R01-S02-B01', 'A01', 'R01', 'S02', 'B01', 1000.00, 'OCCUPIED');

INSERT INTO STORAGE_LOCATIONS (location_id, zone_id, location_type_id, location_code, aisle, rack, shelf, bin, capacity, location_status)
VALUES (3, 3, 3, 'C01-R01-S01-B01', 'C01', 'R01', 'S01', 'B01', 800.00, 'OCCUPIED');

INSERT INTO STORAGE_LOCATIONS (location_id, zone_id, location_type_id, location_code, aisle, rack, shelf, bin, capacity, location_status)
VALUES (4, 4, 1, 'X01-R01-S01-B01', 'X01', 'R01', 'S01', 'B01', 1200.00, 'OCCUPIED');

INSERT INTO EMPLOYEES (employee_id, employee_number, first_name, last_name, email, phone, job_title, hire_date, employment_status)
VALUES (1, 'EMP-1001', 'Ahmed', 'Mansour', 'ahmed.mansour@wms-logistics.eg', '+20-100-555-0101', 'Warehouse Manager', DATE '2023-03-15', 'ACTIVE');

INSERT INTO EMPLOYEES (employee_id, employee_number, first_name, last_name, email, phone, job_title, hire_date, employment_status)
VALUES (2, 'EMP-1002', 'Sara', 'El-Sayed', 'sara.elsayed@wms-logistics.eg', '+20-100-555-0102', 'Inventory Clerk', DATE '2024-01-10', 'ACTIVE');

INSERT INTO EMPLOYEES (employee_id, employee_number, first_name, last_name, email, phone, job_title, hire_date, employment_status)
VALUES (3, 'EMP-1003', 'Omar', 'Farouk', 'omar.farouk@wms-logistics.eg', '+20-100-555-0103', 'Procurement Officer', DATE '2023-08-01', 'ACTIVE');

INSERT INTO EMPLOYEES (employee_id, employee_number, first_name, last_name, email, phone, job_title, hire_date, employment_status)
VALUES (4, 'EMP-1004', 'Mona', 'Kamel', 'mona.kamel@wms-logistics.eg', '+20-100-555-0104', 'Receiving Specialist', DATE '2024-05-20', 'ACTIVE');

INSERT INTO EMPLOYEES (employee_id, employee_number, first_name, last_name, email, phone, job_title, hire_date, employment_status)
VALUES (5, 'EMP-1005', 'Tarek', 'Hassan', 'tarek.hassan@wms-logistics.eg', '+20-100-555-0105', 'Fleet Driver', DATE '2022-11-01', 'ACTIVE');

INSERT INTO WAREHOUSE_STAFF_ASSIGNMENTS (assignment_id, warehouse_id, employee_id, assigned_role, start_date, end_date, is_primary)
VALUES (1, 1, 1, 'Site Manager', DATE '2023-03-15', NULL, 'Y');

INSERT INTO WAREHOUSE_STAFF_ASSIGNMENTS (assignment_id, warehouse_id, employee_id, assigned_role, start_date, end_date, is_primary)
VALUES (2, 1, 2, 'Lead Inventory Clerk', DATE '2024-01-10', NULL, 'Y');

INSERT INTO WAREHOUSE_STAFF_ASSIGNMENTS (assignment_id, warehouse_id, employee_id, assigned_role, start_date, end_date, is_primary)
VALUES (3, 2, 2, 'Regional Audit Clerk', DATE '2025-01-01', NULL, 'N');

-- ============================================================================
-- MODULE B: PRODUCT CATALOG
-- ============================================================================

INSERT INTO PRODUCT_CATEGORIES (category_id, parent_category_id, category_name, description, is_active)
VALUES (1, NULL, 'Electronics & Hardware', 'Industrial and consumer electronic devices', 'Y');

INSERT INTO PRODUCT_CATEGORIES (category_id, parent_category_id, category_name, description, is_active)
VALUES (2, 1, 'Barcode & POS Equipment', 'Scanners, thermal printers, and handheld terminals', 'Y');

INSERT INTO PRODUCT_CATEGORIES (category_id, parent_category_id, category_name, description, is_active)
VALUES (3, NULL, 'Pharmaceuticals & Cold Chain', 'Temperature-sensitive medical supplies', 'Y');

INSERT INTO UNITS_OF_MEASURE (uom_id, uom_code, uom_name, uom_type, description)
VALUES (1, 'PCS', 'Pieces', 'COUNT', 'Individual discrete unit');

INSERT INTO UNITS_OF_MEASURE (uom_id, uom_code, uom_name, uom_type, description)
VALUES (2, 'BOX', 'Box', 'COUNT', 'Standard inner carton box');

INSERT INTO UNITS_OF_MEASURE (uom_id, uom_code, uom_name, uom_type, description)
VALUES (3, 'CASE', 'Master Case', 'COUNT', 'Bulk outer shipping case');

INSERT INTO PRODUCTS (product_id, category_id, base_uom_id, sku, product_name, description, reorder_level, reorder_quantity, track_lot, track_expiry, product_status)
VALUES (1, 2, 1, 'SKU-SCN-101', 'Industrial 2D Wireless Barcode Scanner', 'Rugged handheld QR/2D warehouse scanner', 50, 150, 'N', 'N', 'ACTIVE');

INSERT INTO PRODUCTS (product_id, category_id, base_uom_id, sku, product_name, description, reorder_level, reorder_quantity, track_lot, track_expiry, product_status)
VALUES (2, 2, 1, 'SKU-PRT-202', 'Direct Thermal Label Printer 4-Inch', 'High-speed shipping label printer', 30, 80, 'N', 'N', 'ACTIVE');

INSERT INTO PRODUCTS (product_id, category_id, base_uom_id, sku, product_name, description, reorder_level, reorder_quantity, track_lot, track_expiry, product_status)
VALUES (3, 3, 1, 'SKU-MED-303', 'Sterile Vaccine Vial Pack (10ml)', 'Cold-chain biological storage vials', 200, 500, 'Y', 'Y', 'ACTIVE');

INSERT INTO PRODUCT_UOM_CONVERSIONS (conversion_id, product_id, from_uom_id, to_uom_id, conversion_factor)
VALUES (1, 1, 3, 1, 20.000000); -- 1 Master Case = 20 Scanners

INSERT INTO PRODUCT_UOM_CONVERSIONS (conversion_id, product_id, from_uom_id, to_uom_id, conversion_factor)
VALUES (2, 3, 2, 1, 50.000000); -- 1 Box = 50 Vials

-- ============================================================================
-- MODULE I (PART 1): SYSTEM USERS & SECURITY ROLES
-- ============================================================================

INSERT INTO SYSTEM_USERS (user_id, employee_id, username, password_hash, email, account_status)
VALUES (1, 1, 'amansour', 'SHA256$9f86d081884c7d659a2feaa0c55ad015', 'ahmed.mansour@wms-logistics.eg', 'ACTIVE');

INSERT INTO SYSTEM_USERS (user_id, employee_id, username, password_hash, email, account_status)
VALUES (2, 2, 'selsayed', 'SHA256$4b227777d4dd1fc61c6f884f48641d02', 'sara.elsayed@wms-logistics.eg', 'ACTIVE');

INSERT INTO SYSTEM_USERS (user_id, employee_id, username, password_hash, email, account_status)
VALUES (3, 3, 'ofarouk', 'SHA256$ef2d127de37b942baad06145e54b0c61', 'omar.farouk@wms-logistics.eg', 'ACTIVE');

INSERT INTO ROLES (role_id, role_name, role_description, is_active)
VALUES (1, 'WAREHOUSE_MANAGER', 'Full operational oversight of assigned warehouses', 'Y');

INSERT INTO ROLES (role_id, role_name, role_description, is_active)
VALUES (2, 'INVENTORY_CLERK', 'Stock adjustments, transfers, and cycle counts', 'Y');

INSERT INTO ROLES (role_id, role_name, role_description, is_active)
VALUES (3, 'PROCUREMENT_OFFICER', 'Manage suppliers, requisitions, and purchase orders', 'Y');

INSERT INTO PERMISSIONS (permission_id, permission_code, permission_name, permission_description)
VALUES (1, 'STOCK_ADJUST_APPROVE', 'Approve Stock Adjustments', 'Authorize inventory write-offs and adjustments');

INSERT INTO PERMISSIONS (permission_id, permission_code, permission_name, permission_description)
VALUES (2, 'STOCK_TRANSFER_EXEC', 'Execute Stock Transfers', 'Move stock across locations and warehouses');

INSERT INTO PERMISSIONS (permission_id, permission_code, permission_name, permission_description)
VALUES (3, 'PO_CREATE', 'Create Purchase Orders', 'Issue formal purchase orders to vendors');

INSERT INTO ROLE_PERMISSIONS (role_id, permission_id) VALUES (1, 1);
INSERT INTO ROLE_PERMISSIONS (role_id, permission_id) VALUES (1, 2);
INSERT INTO ROLE_PERMISSIONS (role_id, permission_id) VALUES (2, 2);
INSERT INTO ROLE_PERMISSIONS (role_id, permission_id) VALUES (3, 3);

INSERT INTO USER_ROLES (user_role_id, user_id, role_id, warehouse_id) VALUES (1, 1, 1, 1);
INSERT INTO USER_ROLES (user_role_id, user_id, role_id, warehouse_id) VALUES (2, 2, 2, 1);
INSERT INTO USER_ROLES (user_role_id, user_id, role_id, warehouse_id) VALUES (3, 3, 3, NULL);

-- ============================================================================
-- MODULE D & C: PROCUREMENT, LOTS, RECEIVING & INVENTORY BALANCES
-- ============================================================================

INSERT INTO SUPPLIERS (supplier_id, supplier_code, supplier_name, contact_name, email, phone, address, city, country, supplier_status)
VALUES (1, 'SUP-101', 'TechScan Global Solutions', 'Khaled Nabil', 'orders@techscan.com', '+20-2-2777-8899', '45 Smart Village', 'Giza', 'Egypt', 'ACTIVE');

INSERT INTO SUPPLIERS (supplier_id, supplier_code, supplier_name, contact_name, email, phone, address, city, country, supplier_status)
VALUES (2, 'SUP-102', 'BioMed Cold Logistics Ltd', 'Dr. Nadia Salem', 'supply@biomed-eg.com', '+20-3-5888-1122', '12 Borg El Arab Industrial', 'Alexandria', 'Egypt', 'ACTIVE');

INSERT INTO SUPPLIER_PRODUCTS (supplier_product_id, supplier_id, product_id, supplier_product_code, unit_price, lead_time_days, is_preferred)
VALUES (1, 1, 1, 'TS-2D-900', 1200.00, 3, 'Y');

INSERT INTO SUPPLIER_PRODUCTS (supplier_product_id, supplier_id, product_id, supplier_product_code, unit_price, lead_time_days, is_preferred)
VALUES (2, 1, 2, 'TS-PRT-400', 3500.00, 5, 'Y');

INSERT INTO SUPPLIER_PRODUCTS (supplier_product_id, supplier_id, product_id, supplier_product_code, unit_price, lead_time_days, is_preferred)
VALUES (3, 2, 3, 'BM-VAC-10', 85.00, 2, 'Y');

INSERT INTO PURCHASE_REQUISITIONS (requisition_id, warehouse_id, requested_by, requisition_date, requisition_status, priority, notes)
VALUES (1, 1, 2, DATE '2026-11-01', 'ORDERED', 'HIGH', 'Q4 stock replenishment for Cairo Hub');

INSERT INTO PURCHASE_REQUISITION_LINES (requisition_id, line_number, product_id, requested_quantity, needed_by_date)
VALUES (1, 1, 1, 200, DATE '2026-11-10');

INSERT INTO PURCHASE_REQUISITION_LINES (requisition_id, line_number, product_id, requested_quantity, needed_by_date)
VALUES (1, 2, 3, 600, DATE '2026-11-08');

INSERT INTO PURCHASE_ORDERS (purchase_order_id, supplier_id, warehouse_id, created_by, po_number, order_date, expected_delivery_date, po_status, total_amount)
VALUES (1, 1, 1, 3, 'PO-2026-0001', DATE '2026-11-02', DATE '2026-11-07', 'RECEIVED', 240000.00);

INSERT INTO PURCHASE_ORDERS (purchase_order_id, supplier_id, warehouse_id, created_by, po_number, order_date, expected_delivery_date, po_status, total_amount)
VALUES (2, 2, 1, 3, 'PO-2026-0002', DATE '2026-11-02', DATE '2026-11-06', 'PARTIALLY_RECEIVED', 51000.00);

INSERT INTO PURCHASE_ORDER_LINES (purchase_order_id, line_number, product_id, requisition_id, requisition_line_number, ordered_quantity, unit_price)
VALUES (1, 1, 1, 1, 1, 200, 1200.00);

INSERT INTO PURCHASE_ORDER_LINES (purchase_order_id, line_number, product_id, requisition_id, requisition_line_number, ordered_quantity, unit_price)
VALUES (2, 1, 3, 1, 2, 600, 85.00);

INSERT INTO INVENTORY_LOTS (lot_id, product_id, lot_number, manufacture_date, expiry_date, lot_status)
VALUES (1, 3, 'LOT-VAC-2026A', DATE '2026-10-01', DATE '2027-10-01', 'ACTIVE');

INSERT INTO GOODS_RECEIPTS (goods_receipt_id, purchase_order_id, warehouse_id, received_by, receipt_number, receipt_date, receipt_status, notes)
VALUES (1, 1, 1, 4, 'GRN-2026-0001', TIMESTAMP '2026-11-06 10:30:00', 'COMPLETED', 'Full delivery verified in good condition');

INSERT INTO GOODS_RECEIPTS (goods_receipt_id, purchase_order_id, warehouse_id, received_by, receipt_number, receipt_date, receipt_status, notes)
VALUES (2, 2, 1, 4, 'GRN-2026-0002', TIMESTAMP '2026-11-06 14:15:00', 'COMPLETED', 'First batch received into cold chain bay');

-- Note: 3NF Refined - product_id derived from PURCHASE_ORDER_LINES
INSERT INTO GOODS_RECEIPT_LINES (goods_receipt_id, line_number, purchase_order_id, po_line_number, destination_location_id, lot_id, received_quantity)
VALUES (1, 1, 1, 1, 1, NULL, 200);

INSERT INTO GOODS_RECEIPT_LINES (goods_receipt_id, line_number, purchase_order_id, po_line_number, destination_location_id, lot_id, received_quantity)
VALUES (2, 1, 2, 1, 3, 1, 450);

-- Inventory Balances (including a low-stock item for Product 2 at Location 2)
INSERT INTO INVENTORY_BALANCES (balance_id, product_id, location_id, lot_id, quantity_on_hand, quantity_reserved)
VALUES (1, 1, 1, NULL, 200, 40);

INSERT INTO INVENTORY_BALANCES (balance_id, product_id, location_id, lot_id, quantity_on_hand, quantity_reserved)
VALUES (2, 2, 2, NULL, 18, 5); -- Below reorder_level (30) -> triggers Low Stock Report

INSERT INTO INVENTORY_BALANCES (balance_id, product_id, location_id, lot_id, quantity_on_hand, quantity_reserved)
VALUES (3, 3, 3, 1, 450, 100);

INSERT INTO INVENTORY_BALANCES (balance_id, product_id, location_id, lot_id, quantity_on_hand, quantity_reserved)
VALUES (4, 1, 4, NULL, 75, 0);

-- Stock Adjustment & Transfer Samples
INSERT INTO STOCK_ADJUSTMENTS (adjustment_id, warehouse_id, created_by, approved_by, adjustment_date, adjustment_reason, adjustment_status, approved_at)
VALUES (1, 1, 2, 1, TIMESTAMP '2026-11-10 09:00:00', 'DAMAGED', 'POSTED', TIMESTAMP '2026-11-10 09:30:00');

INSERT INTO STOCK_ADJUSTMENT_LINES (adjustment_id, line_number, product_id, location_id, lot_id, quantity_adjusted, line_notes)
VALUES (1, 1, 2, 2, NULL, -2, 'Two printer units damaged during forklift handling');

INSERT INTO STOCK_TRANSFERS (transfer_id, source_warehouse_id, destination_warehouse_id, requested_by, transfer_date, transfer_status, notes)
VALUES (1, 1, 2, 2, TIMESTAMP '2026-11-12 11:00:00', 'COMPLETED', 'Inter-warehouse stock balancing to Alexandria');

INSERT INTO STOCK_TRANSFER_LINES (transfer_id, line_number, product_id, lot_id, source_location_id, destination_location_id, quantity_transferred)
VALUES (1, 1, 1, NULL, 1, 4, 25);

INSERT INTO CYCLE_COUNTS (cycle_count_id, warehouse_id, conducted_by, count_date, count_status, notes)
VALUES (1, 1, 2, DATE '2026-11-15', 'RECONCILED', 'Monthly cycle count for Zone Z-BLK-01');

INSERT INTO CYCLE_COUNT_LINES (cycle_count_id, line_number, product_id, location_id, lot_id, expected_quantity, counted_quantity)
VALUES (1, 1, 1, 1, NULL, 200, 198);

-- ============================================================================
-- MODULE E: CUSTOMER ORDERS & FULFILLMENT
-- ============================================================================

INSERT INTO CUSTOMERS (customer_id, customer_code, customer_name, customer_type, email, phone, customer_status)
VALUES (1, 'CUST-501', 'Nile Retail Group', 'RETAIL', 'procurement@nileretail.eg', '+20-2-2333-4455', 'ACTIVE');

INSERT INTO CUSTOMERS (customer_id, customer_code, customer_name, customer_type, email, phone, customer_status)
VALUES (2, 'CUST-502', 'Delta Medical Hospitals', 'CORPORATE', 'supply@deltahospitals.eg', '+20-50-222-3344', 'ACTIVE');

INSERT INTO CUSTOMER_ADDRESSES (address_id, customer_id, address_type, address_line, city, state, country, postal_code, is_default)
VALUES (1, 1, 'SHIPPING', '22 Tahrir Square, Downtown', 'Cairo', 'Cairo', 'Egypt', '11511', 'Y');

INSERT INTO CUSTOMER_ADDRESSES (address_id, customer_id, address_type, address_line, city, state, country, postal_code, is_default)
VALUES (2, 2, 'SHIPPING', '105 El-Gomhouria Street', 'Mansoura', 'Dakahlia', 'Egypt', '35511', 'Y');

INSERT INTO SALES_ORDERS (sales_order_id, customer_id, shipping_address_id, warehouse_id, created_by, order_number, order_date, order_status, payment_status, total_amount, delivery_instructions)
VALUES (1, 1, 1, 1, 2, 'SO-2026-0001', TIMESTAMP '2026-11-18 10:00:00', 'SHIPPED', 'PAID', 60000.00, 'Deliver at loading dock B before 3 PM');

INSERT INTO SALES_ORDERS (sales_order_id, customer_id, shipping_address_id, warehouse_id, created_by, order_number, order_date, order_status, payment_status, total_amount, delivery_instructions)
VALUES (2, 2, 2, 1, 2, 'SO-2026-0002', TIMESTAMP '2026-11-19 12:30:00', 'ALLOCATED', 'COD', 12000.00, 'Maintain cold chain 2C-8C during transit');

INSERT INTO SALES_ORDER_LINES (sales_order_id, line_number, product_id, ordered_quantity, unit_price, line_status)
VALUES (1, 1, 1, 40, 1500.00, 'SHIPPED');

INSERT INTO SALES_ORDER_LINES (sales_order_id, line_number, product_id, ordered_quantity, unit_price, line_status)
VALUES (2, 1, 3, 100, 120.00, 'RESERVED');

INSERT INTO ORDER_STATUS_HISTORY (history_id, sales_order_id, changed_by, old_status, new_status, changed_at, remarks)
VALUES (1, 1, 2, 'PENDING', 'SHIPPED', TIMESTAMP '2026-11-18 15:45:00', 'Picked, packed, and dispatched via carrier');

INSERT INTO INVENTORY_RESERVATIONS (reservation_id, sales_order_id, order_line_number, balance_id, reserved_quantity, reservation_status)
VALUES (1, 2, 1, 3, 100, 'ACTIVE');

INSERT INTO PICK_TASKS (pick_task_id, sales_order_id, order_line_number, source_location_id, lot_id, assigned_to, quantity_to_pick, quantity_picked, pick_status, completed_at)
VALUES (1, 1, 1, 1, NULL, 2, 40, 40, 'COMPLETED', TIMESTAMP '2026-11-18 14:00:00');

-- ============================================================================
-- MODULE F & G: SHIPPING, DELIVERY & TRACKING
-- ============================================================================

INSERT INTO CARRIERS (carrier_id, carrier_name, contact_name, phone, email, carrier_status)
VALUES (1, 'EgyptExpress Freight', 'Mahmoud Sami', '+20-2-2666-7788', 'dispatch@egyptexpress.eg', 'ACTIVE');

INSERT INTO VEHICLES (vehicle_id, carrier_id, plate_number, vehicle_type, max_capacity, vehicle_status)
VALUES (1, 1, 'CAI-8492', 'BOX_TRUCK', 5000.00, 'IN_USE');

INSERT INTO DRIVERS (driver_id, employee_id, first_name, last_name, phone, license_number, license_expiry, driver_type, driver_status)
VALUES (1, 5, 'Tarek', 'Hassan', '+20-100-555-0105', 'DL-EG-998877', DATE '2028-06-30', 'INTERNAL', 'ON_DUTY');

INSERT INTO DELIVERY_ROUTES (route_id, route_name, start_location, end_location, estimated_distance, estimated_duration_minutes, route_status)
VALUES (1, 'Cairo-Downtown-Express', 'Cairo Central Distribution Hub', 'Downtown Cairo Commercial District', 42.50, 90, 'ACTIVE');

INSERT INTO ROUTE_STOPS (route_id, stop_sequence, customer_address_id, stop_name, estimated_arrival_offset_min)
VALUES (1, 1, 1, 'Nile Retail Group - Main Dock', 75);

INSERT INTO SHIPMENTS (shipment_id, sales_order_id, warehouse_id, carrier_id, route_id, driver_id, vehicle_id, shipment_number, tracking_number, shipped_date, shipment_status)
VALUES (1, 1, 1, 1, 1, 1, 1, 'SHP-2026-0001', 'TRK-EG-70001', TIMESTAMP '2026-11-18 16:00:00', 'DELIVERED');

-- Note: 3NF Refined - product_id derived from SALES_ORDER_LINES
INSERT INTO SHIPMENT_ITEMS (shipment_id, item_line_number, sales_order_id, order_line_number, lot_id, shipped_quantity)
VALUES (1, 1, 1, 1, NULL, 40);

-- Delivery Schedule showing a 45-minute delay for Shipment Delay Report testing
INSERT INTO DELIVERY_SCHEDULES (schedule_id, shipment_id, planned_dispatch_at, expected_delivery_at, actual_delivery_at, schedule_status, revision_number)
VALUES (1, 1, TIMESTAMP '2026-11-18 16:00:00', TIMESTAMP '2026-11-18 17:30:00', TIMESTAMP '2026-11-18 18:15:00', 'DELAYED', 1);

INSERT INTO DELIVERY_ATTEMPTS (attempt_id, shipment_id, driver_id, attempt_number, attempt_timestamp, attempt_outcome, failure_reason)
VALUES (1, 1, 1, 1, TIMESTAMP '2026-11-18 18:15:00', 'SUCCEEDED', NULL);

INSERT INTO PROOF_OF_DELIVERY (pod_id, shipment_id, recipient_name, delivered_at, signature_reference, delivery_notes)
VALUES (1, 1, 'Youssef Ibrahim (Receiving Supervisor)', TIMESTAMP '2026-11-18 18:15:00', '/signatures/pod_shp_0001.png', 'Signed and stamped');

INSERT INTO TRACKING_EVENTS (tracking_event_id, shipment_id, recorded_by, event_type, event_description, event_timestamp, event_location)
VALUES (1, 1, 1, 'DISPATCHED', 'Shipment departed Cairo Central Hub', TIMESTAMP '2026-11-18 16:00:00', 'Cairo Hub');

INSERT INTO TRACKING_EVENTS (tracking_event_id, shipment_id, recorded_by, event_type, event_description, event_timestamp, event_location)
VALUES (2, 1, 1, 'DELIVERED', 'Shipment delivered to recipient', TIMESTAMP '2026-11-18 18:15:00', 'Downtown Cairo');

INSERT INTO SHIPMENT_LOCATION_UPDATES (location_update_id, shipment_id, latitude, longitude, location_description, data_source, recorded_at)
VALUES (1, 1, 30.044420, 31.235712, 'Arrived at Tahrir Square Drop-off Zone', 'DRIVER_APP', TIMESTAMP '2026-11-18 18:10:00');

INSERT INTO DELIVERY_EXCEPTIONS (exception_id, shipment_id, reported_by, exception_type, exception_description, reported_at, resolution_status, resolved_at)
VALUES (1, 1, 1, 'DELAY', 'Heavy rush-hour traffic congestion on 6th of October Bridge (+45 mins)', TIMESTAMP '2026-11-18 17:15:00', 'RESOLVED', TIMESTAMP '2026-11-18 18:15:00');

-- ============================================================================
-- INVENTORY TRANSACTIONS LEDGER (Explicit Source FKs)
-- ============================================================================

INSERT INTO INVENTORY_TRANSACTIONS (transaction_id, product_id, location_id, lot_id, performed_by, goods_receipt_id, transaction_type, quantity_change, transaction_date, notes)
VALUES (1, 1, 1, NULL, 4, 1, 'RECEIPT', 200, TIMESTAMP '2026-11-06 10:30:00', 'Inbound receipt GRN-2026-0001');

INSERT INTO INVENTORY_TRANSACTIONS (transaction_id, product_id, location_id, lot_id, performed_by, goods_receipt_id, transaction_type, quantity_change, transaction_date, notes)
VALUES (2, 3, 3, 1, 4, 2, 'RECEIPT', 450, TIMESTAMP '2026-11-06 14:15:00', 'Inbound receipt GRN-2026-0002');

INSERT INTO INVENTORY_TRANSACTIONS (transaction_id, product_id, location_id, lot_id, performed_by, adjustment_id, transaction_type, quantity_change, transaction_date, notes)
VALUES (3, 2, 2, NULL, 2, 1, 'ADJUSTMENT', -2, TIMESTAMP '2026-11-10 09:30:00', 'Damaged stock write-off');

INSERT INTO INVENTORY_TRANSACTIONS (transaction_id, product_id, location_id, lot_id, performed_by, shipment_id, transaction_type, quantity_change, transaction_date, notes)
VALUES (4, 1, 1, NULL, 2, 1, 'SHIPMENT', -40, TIMESTAMP '2026-11-18 16:00:00', 'Outbound dispatch SHP-2026-0001');

-- ============================================================================
-- MODULE H & I: ALERTS, NOTIFICATIONS & AUDIT LOGS
-- ============================================================================

INSERT INTO ALERT_RULES (alert_rule_id, rule_name, rule_type, threshold_value, severity, is_active)
VALUES (1, 'Low Stock Threshold Alert', 'LOW_STOCK', 1.000, 'HIGH', 'Y');

INSERT INTO ALERT_RULES (alert_rule_id, rule_name, rule_type, threshold_value, severity, is_active)
VALUES (2, 'Shipment Delay > 30 Mins', 'SHIPMENT_DELAY', 30.000, 'MEDIUM', 'Y');

INSERT INTO SYSTEM_ALERTS (alert_id, alert_rule_id, balance_id, shipment_id, alert_title, alert_message, severity, alert_status)
VALUES (1, 1, 2, NULL, 'Low Stock: Thermal Label Printer', 'Available quantity (13) is below reorder level (30) in WH-CAI-01.', 'HIGH', 'OPEN');

INSERT INTO NOTIFICATION_DISPATCHES (dispatch_id, alert_id, recipient_user_id, recipient_address, notification_channel, delivery_status, delivery_response)
VALUES (1, 1, 3, 'omar.farouk@wms-logistics.eg', 'EMAIL', 'SENT', '250 OK - Queued for delivery');

INSERT INTO AUDIT_LOGS (audit_id, user_id, action_type, entity_name, record_identifier, old_values, new_values)
VALUES (1, 1, 'APPROVE', 'STOCK_ADJUSTMENTS', '1', '{"status":"DRAFT"}', '{"status":"POSTED"}');

COMMIT;
