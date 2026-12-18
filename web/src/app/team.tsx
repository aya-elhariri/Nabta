import { useQuery, useQueryClient } from "@tanstack/react-query";
import { useRef, useState, useEffect } from "react";
import { api, Row, label, display } from "./model";
import {
  ShieldCheck,
  UserPlus,
  X,
  Search,
  Building2,
  PackageCheck,
} from "lucide-react";
type Directory = {
  me: number;
  people: Row[];
  sites: Row[];
  companies: Row[];
  roles: Record<string, string>;
  employees: Row[];
};
function Assign({
  d,
  p,
  close,
}: {
  d: Directory;
  p: Row;
  close: (message?: string) => void;
}) {
  const [role, choose] = useState(String(p.role || "")),
    [saving, busy] = useState(false),
    [error, fail] = useState("");
  const ref = useRef<HTMLDialogElement>(null);
  useEffect(() => {
    ref.current?.showModal();
  }, []);
  const internal =
    role &&
    !["SYSTEM_ADMIN", "EXECUTIVE_MANAGER", "CLIENT_COMPANY"].includes(role);
  const id = Number(p.user_id) || null;
  return (
    <dialog
      ref={ref}
      onCancel={(e) => {
        e.preventDefault();
        if (!saving) close();
      }}
    >
      <form
        onSubmit={async (e) => {
          e.preventDefault();
          if (saving) return;
          const values = Object.fromEntries(new FormData(e.currentTarget));
          busy(true);
          try {
            await api("/team", "POST", {
              ...values,
              user_id: id,
              active: values.active === "yes",
              warehouse_id: Number(values.warehouse_id) || null,
              employee_id: Number(values.employee_id) || null,
              customer_id: Number(values.customer_id) || null,
              password: values.password || null,
            });
            close(String(values.username) + " · Access saved");
          } catch (e) {
            fail((e as Error).message);
            busy(false);
          }
        }}
      >
        <div className="modalhead">
          <h2>{id ? "Manage access" : "Create account"}</h2>
          <button
            type="button"
            aria-label="Close"
            disabled={saving}
            onClick={() => close()}
          >
            <X />
          </button>
        </div>
        <div className="fields">
          <label>
            Username
            <input
              name="username"
              required
              defaultValue={String(p.username || "")}
            />
          </label>
          <label>
            Email
            <input
              name="email"
              type="email"
              readOnly={!!id}
              required
              defaultValue={String(p.email || "")}
            />
          </label>
          <label>
            Role
            <select
              name="role"
              required
              value={role}
              onChange={(e) => choose(e.target.value)}
            >
              <option value="">Choose role</option>
              {Object.keys(d.roles).map((r) => (
                <option key={r} value={r}>
                  {label(r)}
                </option>
              ))}
            </select>
          </label>
          <label>
            Sign-in
            <select
              name="active"
              defaultValue={!id || p.account_status === "ACTIVE" ? "yes" : "no"}
            >
              <option value="yes">Enabled</option>
              <option value="no">Suspended</option>
            </select>
          </label>
          {role && (
            <p className="scopehint">
              <ShieldCheck size={18} />
              {d.roles[role]}
            </p>
          )}
          {internal && (
            <>
              <label>
                Warehouse access
                <select
                  name="warehouse_id"
                  required
                  defaultValue={
                    id && p.role ? String(p.warehouse_id ?? "all") : ""
                  }
                >
                  <option value="">Select scope</option>
                  {d.sites.map((w) => (
                    <option key={w.warehouse_id} value={String(w.warehouse_id)}>
                      {w.warehouse_name}
                    </option>
                  ))}
                  <option value="all">All warehouses</option>
                </select>
              </label>
              <label>
                Employee profile
                <select
                  name="employee_id"
                  defaultValue={String(p.employee_id || "")}
                >
                  <option value="">Create from username</option>
                  {d.employees
                    .filter(
                      (e) =>
                        !d.people.some(
                          (x) =>
                            x.employee_id === e.employee_id && x.user_id !== id,
                        ),
                    )
                    .map((e) => (
                      <option key={e.employee_id} value={String(e.employee_id)}>
                        {e.first_name} {e.last_name}
                      </option>
                    ))}
                </select>
              </label>
            </>
          )}
          {role === "CLIENT_COMPANY" && (
            <label>
              Company
              <select
                name="customer_id"
                defaultValue={String(p.customer_id || "")}
                required
              >
                <option value="">Choose company</option>
                {d.companies.map((c) => (
                  <option key={c.customer_id} value={String(c.customer_id)}>
                    {c.customer_name}
                  </option>
                ))}
              </select>
            </label>
          )}
          <label>
            {id ? "New password (optional)" : "Initial password"}
            <input
              name="password"
              type="password"
              autoComplete="new-password"
              placeholder="At least 12 characters"
              minLength={12}
              required={!id}
            />
          </label>
        </div>
        {id && (
          <p className="summary">
            Saving replaces previous role assignments and ends existing sessions
            on their next request.
          </p>
        )}
        {error && <p role="alert">{error}</p>}
        <footer>
          <button
            type="button"
            className="outline"
            disabled={saving}
            onClick={() => close()}
          >
            Cancel
          </button>
          <button disabled={saving} className="primary">
            {id ? "Save access" : "Create account"}
          </button>
        </footer>
      </form>
    </dialog>
  );
}
export function Team() {
  const { data: d, error } = useQuery({
    queryKey: ["team"],
    queryFn: () => api<Directory>("/team"),
  });
  const client = useQueryClient(),
    [edit, set] = useState<Row | null>(null),
    [q, search] = useState(""),
    [message, note] = useState("");
  if (!d) return <p>{error?.message || "Loading accounts…"}</p>;
  const people = d.people.filter((p) =>
    [p.email, p.username, label(String(p.role || "unassigned"))]
      .join(" ")
      .toLowerCase()
      .includes(q.toLowerCase()),
  );
  return (
    <>
      <div className="tools">
        <label className="navsearch">
          <Search size={16} />
          <input
            aria-label="Find a user"
            placeholder="Find a user or role"
            value={q}
            onChange={(e) => search(e.target.value)}
          />
        </label>
        <div className="grow" />
        <button className="primary" onClick={() => set({})}>
          <UserPlus size={16} />
          Create account
        </button>
      </div>
      {message && (
        <p role="status" className="success">
          {message}
        </p>
      )}
      <div className="teamgrid">
        <article className="panel">
          <h2>
            Team access <span className="badge">{people.length} accounts</span>
          </h2>
          {people.map((p) => (
            <div className="personrow" key={p.user_id}>
              <i>{String(p.username)[0].toUpperCase()}</i>
              <div>
                <b>{p.username}</b>
                <small>{p.email}</small>
                <small>
                  {label(String(p.role || "Assignment needed"))} ·{" "}
                  {p.account_status !== "ACTIVE"
                    ? "Suspended"
                    : p.customer_id
                      ? d.companies.find((c) => c.customer_id === p.customer_id)
                          ?.customer_name
                      : p.warehouse_id
                        ? d.sites.find((w) => w.warehouse_id === p.warehouse_id)
                            ?.warehouse_name
                        : p.role
                          ? "Enabled"
                          : "No access"}
                </small>
              </div>
              {p.user_id === d.me ? (
                <span className="badge">You</span>
              ) : (
                <button className="outline" onClick={() => set(p)}>
                  Manage
                </button>
              )}
            </div>
          ))}
          {!people.length && <p className="empty">No matching accounts</p>}
        </article>
        <article className="panel">
          <h2>
            Role permissions <ShieldCheck size={20} />
          </h2>
          {Object.entries(d.roles).map(([r, text]) => (
            <div key={r} className="notice">
              <b>{label(r)}</b>
              <p>{text}</p>
            </div>
          ))}
        </article>
      </div>
      {edit && (
        <Assign
          d={d}
          p={edit}
          close={(msg) => {
            set(null);
            if (msg) {
              note(msg);
              client.invalidateQueries();
            }
          }}
        />
      )}
    </>
  );
}
export function Portal() {
  const { data: d, error } = useQuery({
    queryKey: ["portal"],
    queryFn: () =>
      api<{ name: string; orders: Row[]; events: Row[]; items: Row[] }>(
        "/portal",
      ),
  });
  if (!d) return <p>{error?.message || "Loading orders…"}</p>;
  return (
    <>
      <h2 className="tools">
        <Building2 />
        {d.name}
      </h2>
      {d.orders.map((o) => (
        <article
          className="panel shipment"
          key={String(o.order_number) + o.shipment_number}
        >
          <h2>
            {o.order_number}
            <span className="badge">
              {label(String(o.shipment_status || o.order_status))}
            </span>
          </h2>
          <p>
            Ordered {display(o.order_date)} · {label(String(o.payment_status))}{" "}
            · Total {display(o.total_amount)}
          </p>
          {d.items
            .filter((i) => i.order_number === o.order_number)
            .map((item, n) => (
              <div className="feed" key={n}>
                <PackageCheck size={18} />
                {item.product_name}
                <b>× {item.ordered_quantity}</b>
              </div>
            ))}
          <p>
            {o.tracking_number
              ? "Tracking · " + o.tracking_number
              : "Awaiting tracking number"}
          </p>
          {o.shipment_number && (
            <details open>
              <summary>Delivery timeline</summary>
              {d.events
                .filter((e) => e.shipment_number === o.shipment_number)
                .map((e, i) => (
                  <div key={i} className="feed">
                    <i>✓</i>
                    {label(String(e.event_type))} · {e.event_location}
                    <small>{display(e.event_timestamp)}</small>
                  </div>
                ))}
              {o.delivered_at && <p>Delivered {display(o.delivered_at)}</p>}
            </details>
          )}
        </article>
      ))}
      {!d.orders.length && <p>No orders yet.</p>}
    </>
  );
}
