import {
  Boxes,
  Warehouse,
  ShoppingCart,
  Truck,
  PackageOpen,
  Route,
  Bell,
  Users,
  ChartNoAxesCombined,
  Layers,
} from "lucide-react";
export type Row = Record<string, string | number | null>;
export type Col = {
  required: boolean;
  type: string;
  options?: string[];
  ref?: string;
  default?: string;
  sql?: string;
};
export type Table = {
  cols: Record<string, Col>;
  pk: string[];
  create: string[];
  edit: string[];
  actions: Record<string, string[]>;
};
export type User = {
  name: string;
  email: string;
  preview: boolean;
  roles: string[];
  role: string;
  summary: string;
  tables: Record<string, Table>;
  reports: string[];
  warehouses: {
    warehouse_id: number;
    warehouse_name: string;
    warehouse_code: string;
  }[];
};
export type Result = {
  columns: string[];
  rows: Row[];
  total: number;
  date?: string;
};
export type Dash = {
  products: number;
  orders: number;
  shipments: number;
  alerts: number;
  stock: {
    product_name: string;
    sku: string;
    available_qty: number;
    reserved_qty: number;
    uom_code: string;
  }[];
  capacity: {
    warehouse_id: number;
    warehouse_name: string;
    utilization: number;
  }[];
};
export const groups = [
  [
    "Inventory",
    Boxes,
    "inventory_balances inventory_lots inventory_transactions stock_transfers stock_transfer_lines stock_adjustments stock_adjustment_lines cycle_counts cycle_count_lines",
  ],
  [
    "Catalog",
    Layers,
    "products product_categories units_of_measure product_uom_conversions suppliers supplier_products",
  ],
  [
    "Warehouses",
    Warehouse,
    "warehouses warehouse_zones storage_locations location_types employees warehouse_staff_assignments",
  ],
  [
    "Procurement",
    PackageOpen,
    "purchase_requisitions purchase_requisition_lines purchase_orders purchase_order_lines goods_receipts goods_receipt_lines",
  ],
  [
    "Sales & picking",
    ShoppingCart,
    "sales_orders sales_order_lines customers customer_addresses inventory_reservations pick_tasks order_status_history",
  ],
  [
    "Logistics",
    Truck,
    "shipments shipment_items carriers drivers vehicles delivery_routes route_stops delivery_schedules delivery_attempts proof_of_delivery",
  ],
  [
    "Tracking",
    Route,
    "tracking_events shipment_location_updates delivery_exceptions",
  ],
  ["Alerts", Bell, "system_alerts alert_rules notification_dispatches"],
  ["Reports", ChartNoAxesCombined, ""],
  [
    "Administration",
    Users,
    "system_users roles permissions role_permissions user_roles audit_logs",
  ],
] as const;
const r4 = [
  "Stock by zone and lot",
  "Replenishment",
  "Zone capacity",
  "Ordered vs received",
  "Shipment delays",
  "Active partners",
  "Supplied and ordered products",
  "Products never shipped",
  "Carrier performance",
];
export function label(s: string) {
  if (s.startsWith("r4_")) return "R4 · " + r4[Number(s.slice(3)) - 1];
  const x = s
    .replace(/^vw_/, "")
    .replaceAll("_", " ")
    .toLowerCase()
    .replace(/\b(id|sku|uom|po)\b/g, (m) => m.toUpperCase());
  return x.charAt(0).toUpperCase() + x.slice(1);
}
export function display(x: Row[string]) {
  return x == null
    ? "—"
    : typeof x === "number"
      ? x.toLocaleString("en-US", { maximumFractionDigits: 6 })
      : x.replace(
          /^(\d{4}-\d\d-\d\d)[T ](\d\d:\d\d):\d\d(?:\.\d+)?$/,
          "$1  $2",
        );
}
export const url = "/api/v1";
export async function api<T>(
  path: string,
  method = "GET",
  body?: unknown,
): Promise<T> {
  const r = await fetch(url + path, {
    method,
    headers: { "Content-Type": "application/json", "X-Nabta": "1" },
    body: body ? JSON.stringify(body) : undefined,
    cache: "no-store",
  });
  if (r.status === 401 && !path.startsWith("/auth"))
    window.dispatchEvent(new Event("expired"));
  const json = await r.json().catch(() => ({
    detail: "Service unavailable. Check the API connection.",
  }));
  if (!r.ok)
    throw Error(
      typeof json.detail === "string"
        ? json.detail
        : "Operation failed. Refresh and check the record.",
    );
  return json;
}
export const titles: Record<string, string> = {
  execute: "Execute transfer",
  post: "Post adjustment",
  reconcile: "Reconcile count",
  receive: "Receive line",
  finish: "Close receipt",
  deliver: "Confirm delivery",
  pick: "Complete pick",
  open: "Open order",
  cancel: "Cancel order",
  reserve: "Reserve stock",
  dispatch: "Dispatch shipment",
  revoke: "Revoke access",
};

export const verbs: Record<string, string> = {
  purchase_requisitions: "Request supplies",
  purchase_requisition_lines: "Request an item",
  purchase_orders: "Create purchase order",
  purchase_order_lines: "Add purchase item",
  sales_orders: "Create sales order",
  sales_order_lines: "Add order item",
  goods_receipts: "Start receiving",
  inventory_lots: "Register lot",
  stock_adjustments: "Request adjustment",
  stock_adjustment_lines: "Specify adjustment",
  stock_transfers: "Plan transfer",
  stock_transfer_lines: "Choose stock to move",
  cycle_counts: "Start count",
  cycle_count_lines: "Record counted stock",
  products: "Register product",
  product_categories: "Create category",
  units_of_measure: "Define unit",
  product_uom_conversions: "Set conversion",
  suppliers: "Register supplier",
  supplier_products: "Link supplier product",
  warehouses: "Open warehouse",
  warehouse_zones: "Create zone",
  storage_locations: "Create location",
  warehouse_staff_assignments: "Assign staff",
  customers: "Register customer",
  customer_addresses: "Add address",
  carriers: "Register carrier",
  vehicles: "Register vehicle",
  drivers: "Register driver",
  delivery_routes: "Plan route",
  route_stops: "Add stop",
  shipments: "Prepare shipment",
  delivery_schedules: "Schedule delivery",
  delivery_attempts: "Log attempt",
  tracking_events: "Post tracking update",
  shipment_location_updates: "Update location",
  delivery_exceptions: "Report issue",
};
export const createName = (t: string) =>
  verbs[t] || "Create " + label(t).toLowerCase();
