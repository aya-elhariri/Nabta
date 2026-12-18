"""One effective job per account. Client roles encode an existing customer key."""

from .db import reports
import re

WM, WS, OM, OS, LM, AD, EX, CL = (
    "WAREHOUSE_MANAGER WAREHOUSE_STAFF OPERATIONS_MANAGER OPERATIONS_STAFF LOGISTICS_MANAGER SYSTEM_ADMIN EXECUTIVE_MANAGER CLIENT_COMPANY".split()
)

descriptions = {
    WM: "Approve adjustments, reconcile counts, execute transfers and manage locations.",
    WS: "Receive goods, complete picks and record counts or stock requests.",
    OM: "Approve purchasing, manage products and suppliers, allocate or cancel orders.",
    OS: "Request supplies, create orders and reserve stock.",
    LM: "Plan shipments and routes, dispatch goods, confirm delivery and resolve exceptions.",
    AD: "Create accounts, assign access, reset passwords and suspend sign-in.",
    EX: "Review performance and export network reports. Read only.",
    CL: "Track only your company's orders and deliveries. Read only.",
}
worker = {WM, WS, OM, OS, LM}


def words(s):
    return set(s.split())


inventory = words(
    "warehouse_zones storage_locations location_types inventory_balances inventory_lots inventory_transactions stock_adjustments stock_adjustment_lines stock_transfers stock_transfer_lines cycle_counts cycle_count_lines goods_receipts goods_receipt_lines pick_tasks purchase_orders purchase_order_lines"
)
catalog = words(
    "product_categories units_of_measure product_uom_conversions products suppliers supplier_products"
)
orders = words(
    "sales_orders sales_order_lines customers customer_addresses order_status_history"
)
operations = (
    orders
    | catalog
    | words(
        "purchase_requisitions purchase_requisition_lines purchase_orders purchase_order_lines inventory_balances inventory_reservations inventory_lots storage_locations goods_receipts goods_receipt_lines"
    )
)
logistics = words(
    "shipments shipment_items carriers vehicles drivers delivery_routes route_stops delivery_attempts delivery_schedules proof_of_delivery tracking_events shipment_location_updates delivery_exceptions"
)
reads = {
    WM: inventory
    | words(
        "employees warehouse_staff_assignments system_alerts sales_orders sales_order_lines"
    ),
    WS: inventory,
    OM: operations | words("system_alerts shipments"),
    OS: operations,
    LM: logistics | orders,
    AD: set(),
    EX: set(reports)
    | words(
        "sales_orders shipments system_alerts inventory_balances inventory_transactions"
    ),
    CL: set(),
}
for role in worker | {EX}:
    reads[role] |= words("warehouses products units_of_measure")
stock = words(
    "stock_transfers stock_transfer_lines stock_adjustments stock_adjustment_lines cycle_counts cycle_count_lines goods_receipts inventory_lots"
)
sales = words(
    "purchase_requisitions purchase_requisition_lines sales_orders sales_order_lines customers customer_addresses"
)
writes = {
    WM: stock | words("storage_locations warehouse_zones warehouse_staff_assignments"),
    WS: stock,
    OM: sales | catalog | words("purchase_orders purchase_order_lines"),
    OS: sales,
    LM: logistics - words("proof_of_delivery shipment_items"),
}
commands = {
    WM: words("execute post reconcile pick receive finish resolve"),
    WS: words("pick receive finish"),
    OM: words("submit approve reject open reserve cancel resolve"),
    OS: words("submit reserve"),
    LM: words("dispatch deliver resolve"),
}


def decode(name):
    if not name:
        return None, None
    match = re.fullmatch(r"CLIENT_COMPANY_([1-9][0-9]{0,9})", name)
    if match:
        return CL, int(match[1])
    return {"INVENTORY_CLERK": WS, "PROCUREMENT_OFFICER": OM, "NABTA_ADMIN": AD}.get(
        name, name
    ), None


def membership(db, uid):
    rows = db.rows(
        """select ur.user_role_id,ur.warehouse_id,r.role_name from user_roles ur join roles r on ur.role_id=r.role_id where r.is_active='Y' and ur.user_id=:u and (ur.expires_at is null or ur.expires_at>CURRENT_TIMESTAMP)""",
        {"u": uid},
    )
    if len(rows) != 1:
        return None
    g = rows[0]
    role, company = decode(g["role_name"])
    if role not in descriptions or (
        role not in worker and g["warehouse_id"] is not None
    ):
        return None
    if role == CL and (
        not company
        or not db.find("customers", customer_id=company, customer_status="ACTIVE")
    ):
        return None
    return [
        int(g["user_role_id"]),
        role,
        company,
        int(g["warehouse_id"]) if g["warehouse_id"] else None,
    ]
