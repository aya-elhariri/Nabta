import { useQueries, useQueryClient } from "@tanstack/react-query";
import { useState } from "react";
import {
  Plus,
  CheckCircle,
  ArrowRight,
  PackageOpen,
  ClipboardList,
  Truck,
  Boxes,
} from "lucide-react";
import { api, Row, Result, User, label, titles, createName } from "./model";
import { Editor } from "./records";
type Job = { t: string; mode: string; row: Row };
const wm = "stock_transfers cycle_counts stock_adjustments goods_receipts";
const ops = "sales_orders purchase_requisitions customers customer_addresses";
const starters: Record<string, string> = {
  WAREHOUSE_MANAGER: wm,
  WAREHOUSE_STAFF:
    "goods_receipts cycle_counts stock_adjustments stock_transfers",
  OPERATIONS_MANAGER: "purchase_orders sales_orders products suppliers",
  OPERATIONS_STAFF: ops,
  LOGISTICS_MANAGER:
    "shipments delivery_schedules tracking_events delivery_exceptions",
};
const queues: Record<string, string[]> = {
  WAREHOUSE_MANAGER: [
    "stock_transfers transfer_status PENDING",
    "stock_adjustments adjustment_status DRAFT",
    "cycle_counts count_status OPEN",
    "system_alerts alert_status OPEN",
    "goods_receipts receipt_status DRAFT",
    "pick_tasks pick_status PENDING",
  ],
  WAREHOUSE_STAFF: [
    "pick_tasks pick_status PENDING",
    "goods_receipts receipt_status DRAFT",
    "cycle_counts count_status OPEN",
    "stock_transfers transfer_status PENDING",
    "stock_adjustments adjustment_status DRAFT",
  ],
  OPERATIONS_MANAGER: [
    "purchase_requisitions requisition_status SUBMITTED",
    "purchase_orders po_status DRAFT",
    "sales_order_lines line_status OPEN",
    "sales_orders order_status PENDING",
    "system_alerts alert_status OPEN",
  ],
  OPERATIONS_STAFF: [
    "purchase_requisitions requisition_status DRAFT",
    "sales_orders order_status PENDING",
    "sales_order_lines line_status OPEN",
  ],
  LOGISTICS_MANAGER: [
    "sales_orders order_status PICKING",
    "shipments shipment_status PREPARING",
    "shipments shipment_status DISPATCHED",
    "shipments shipment_status IN_TRANSIT",
    "shipments shipment_status OUT_FOR_DELIVERY",
    "delivery_exceptions resolution_status OPEN",
  ],
};
const children: Record<string, string> = {
  purchase_orders: "purchase_order_lines",
  purchase_requisitions: "purchase_requisition_lines",
  sales_orders: "sales_order_lines",
  stock_transfers: "stock_transfer_lines",
  cycle_counts: "cycle_count_lines",
  stock_adjustments: "stock_adjustment_lines",
  customers: "customer_addresses",
  delivery_routes: "route_stops",
};
export default function Tasks({
  user,
  wh,
  go,
}: {
  user: User;
  wh: string;
  go: (t: string) => void;
}) {
  const [job, set] = useState<Job | null>(null),
    [msg, note] = useState(""),
    client = useQueryClient();
  const list = (queues[user.role] || []).map((line) => line.split(" "));
  const data = useQueries({
    queries: list.map(([t, k, v]) => ({
      queryKey: ["queue", t, k, v, wh],
      queryFn: () =>
        api<Result>(
          "/records/" +
            t +
            "?field=" +
            k +
            "&value=" +
            v +
            "&size=8&desc=true&" +
            wh,
        ),
    })),
  });
  const icons = [PackageOpen, ClipboardList, Boxes, Truck];
  function start(t: string, row: Row = {}) {
    set({ t, row, mode: "create" });
  }
  return (
    <>
      <section className="quick">
        {starters[user.role].split(" ").map((t, i) => {
          const Icon = icons[i];
          return (
            <button key={t} onClick={() => start(t)} className="panel">
              <i>
                <Icon size={20} />
              </i>
              {createName(t)}
              <Plus size={17} />
            </button>
          );
        })}
      </section>
      {msg && (
        <p className="success" role="status">
          {msg}
        </p>
      )}
      <section className="workgrid">
        <article className="panel">
          <h2>
            Ready for action{" "}
            <span className="badge">
              {data.reduce((n, x) => n + (x.data?.total || 0), 0)} pending
            </span>
          </h2>
          {data.some((x) => x.isLoading) && <p>Checking open work…</p>}
          {data.every((x) => x.data?.total === 0) && (
            <p className="empty">You're up to date. Start a new task above.</p>
          )}
          {list.map(([t, k, v], idx) => {
            const sub = children[t],
              pk = user.tables[t].pk[0],
              result = data[idx];
            if (result.error)
              return (
                <p key={idx} role="alert">
                  {result.error.message}
                </p>
              );
            return result.data?.rows.map((r, n) => {
              const name =
                r.order_number ||
                r.po_number ||
                r.shipment_number ||
                r.receipt_number ||
                r.alert_title ||
                r.exception_description ||
                r.notes ||
                r.adjustment_reason ||
                label(t) + " #" + r[pk];
              return (
                <div key={idx + "-" + n} className="job">
                  <small>
                    {label(t)} · {label(v)}
                  </small>
                  <b>{name}</b>
                  <p>
                    {r.alert_message ||
                      [
                        r.product_id && "Product " + r.product_id,
                        r.line_number && "Line " + r.line_number,
                        r.ordered_quantity && "Quantity " + r.ordered_quantity,
                        r.quantity_to_pick && "Pick " + r.quantity_to_pick,
                        r.tracking_number,
                        r.priority,
                      ]
                        .filter(Boolean)
                        .join(" · ")}
                  </p>
                  <div className="tools">
                    {t === "sales_orders" && v === "PICKING" && (
                      <button
                        className="primary"
                        onClick={() =>
                          start("shipments", {
                            sales_order_id: r.sales_order_id,
                            warehouse_id: r.warehouse_id,
                          })
                        }
                      >
                        Prepare shipment
                      </button>
                    )}
                    {sub &&
                      user.tables[sub]?.create.length > 0 &&
                      v !== "SUBMITTED" && (
                        <button
                          className="outline"
                          onClick={() => start(sub, { [pk]: r[pk] })}
                        >
                          <Plus size={15} />
                          {createName(sub)}
                        </button>
                      )}
                    {(user.tables[t].actions[v] || []).map((a) => (
                      <button
                        key={a}
                        className={
                          ["cancel", "reject", "finish"].includes(a)
                            ? "outline"
                            : "primary"
                        }
                        onClick={() => set({ t, row: r, mode: a })}
                      >
                        {titles[a] || label(a)}
                      </button>
                    ))}
                    <button
                      className="link"
                      onClick={() => set({ t, row: r, mode: "details" })}
                    >
                      Review <ArrowRight size={14} />
                    </button>
                  </div>
                </div>
              );
            });
          })}
        </article>
        <article className="panel">
          <h2>Work queues</h2>
          <p>{user.summary}</p>
          {list.map(([t, k, v], i) => (
            <button
              key={i}
              className="queue"
              onClick={() => {
                sessionStorage.setItem("link:" + t, JSON.stringify([k, v]));
                go(t);
              }}
            >
              <CheckCircle size={16} />
              <div>
                {label(t)}
                <small>{label(v)}</small>
              </div>
              <b>{data[i].data?.total ?? "…"}</b>
              <ArrowRight size={16} />
            </button>
          ))}
        </article>
      </section>
      {job && (
        <Editor
          user={user}
          t={job.t}
          go={go}
          wh={wh}
          dialog={job}
          close={() => set(null)}
          done={(msg, id) => {
            note(msg);
            client.invalidateQueries();
            const sub = children[job.t];
            if (
              job.mode === "create" &&
              id &&
              sub &&
              user.tables[sub]?.create.length
            )
              start(sub, { [user.tables[job.t].pk[0]]: id });
            else set(null);
          }}
          key={job.t + job.mode}
        />
      )}
    </>
  );
}
