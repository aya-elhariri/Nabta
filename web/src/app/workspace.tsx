import { useState, useEffect } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import {
  ArrowUpRight,
  Bell,
  Boxes,
  ChevronDown,
  LayoutDashboard,
  LogOut,
  Menu,
  RefreshCw,
  Search,
  ShoppingCart,
  Truck,
  Warehouse,
  X,
  ArrowRight,
} from "lucide-react";
import {
  BarChart,
  Bar,
  ResponsiveContainer,
  XAxis,
  YAxis,
  Tooltip,
  CartesianGrid,
} from "recharts";
import { User, api, groups, label, Dash, Result, display } from "./model";
import Tasks from "./tasks";
import { Team, Portal } from "./team";
import Records from "./records";
type Go = (s: string) => void;
function Dashboard({ wh, go }: { wh: string; go: Go }) {
  const { data: d, error } = useQuery({
    queryKey: ["dashboard", wh],
    queryFn: () => api<Dash>("/dashboard?" + wh),
  });
  const recent = useQuery({
    queryKey: ["latest", wh],
    queryFn: () =>
      api<Result>("/records/inventory_transactions?size=6&desc=true&" + wh),
  });
  const alerts = useQuery({
    queryKey: ["alerts", wh],
    queryFn: () =>
      api<Result>(
        "/records/system_alerts?field=alert_status&value=OPEN&size=5&desc=true&" +
          wh,
      ),
  });
  if (!d) return <p>{error?.message || "Loading warehouse data…"}</p>;
  const stats = [
    ["Catalog products", d.products, Boxes, "products"],
    ["Open orders", d.orders, ShoppingCart, "sales_orders"],
    ["Active shipments", d.shipments, Truck, "shipments"],
    ["Open alerts", d.alerts, Bell, "system_alerts"],
  ] as const;
  return (
    <>
      <section className="stats">
        {stats.map(([name, value, Icon, t]) => (
          <button key={name} className="panel stat" onClick={() => go(t)}>
            <span>
              <i>
                <Icon size={19} />
              </i>
              {name}
              <ArrowUpRight size={16} />
            </span>
            <strong>{value}</strong>
          </button>
        ))}
      </section>
      <section className="panels">
        <article className="panel">
          <h2>
            Stock by product
            <button onClick={() => go("inventory_balances")}>
              View stock <ArrowRight size={15} />
            </button>
          </h2>
          <div className="key">
            Available <span /> Reserved · base units per SKU
          </div>
          {d.stock.length ? (
            <ResponsiveContainer width="100%" height={232}>
              <BarChart
                data={d.stock}
                margin={{ top: 20, right: 8, left: -16, bottom: 2 }}
              >
                <CartesianGrid vertical={false} stroke="#e6eee8" />
                <XAxis
                  tick={{ fontSize: 11 }}
                  dataKey="sku"
                  axisLine={false}
                  tickLine={false}
                />
                <YAxis
                  tick={{ fontSize: 11 }}
                  axisLine={false}
                  tickLine={false}
                />
                <Tooltip
                  labelFormatter={(_, p) =>
                    p[0]?.payload.product_name + " · " + p[0]?.payload.uom_code
                  }
                />
                <Bar
                  name="Available"
                  stackId="x"
                  maxBarSize={50}
                  dataKey="available_qty"
                  fill="#086838"
                />
                <Bar
                  name="Reserved"
                  maxBarSize={50}
                  stackId="x"
                  dataKey="reserved_qty"
                  fill="#a5d992"
                  radius={[6, 6, 0, 0]}
                />
              </BarChart>
            </ResponsiveContainer>
          ) : (
            <p>No stock recorded.</p>
          )}
        </article>
        <article className="panel">
          <h2>Warehouse utilization</h2>
          <p>Stock on hand as a share of capacity</p>
          {d.capacity.map((w) => (
            <div key={w.warehouse_id} className="meter">
              <b>{w.warehouse_name}</b>
              <strong>{w.utilization}%</strong>
              <progress max="100" value={w.utilization} />
            </div>
          ))}
        </article>
        <article className="panel">
          <h2>
            Recent movements
            <button onClick={() => go("inventory_transactions")}>
              View ledger <ArrowRight size={15} />
            </button>
          </h2>
          {recent.data?.rows.map((r) => (
            <div className="feed" key={r.transaction_id}>
              <i>
                <Boxes size={17} />
              </i>
              <div>
                <b>{label(String(r.transaction_type))}</b>
                <small>
                  Product #{r.product_id} · Location #{r.location_id}
                </small>
              </div>
              <span>{display(r.transaction_date)}</span>
              <strong>
                {Number(r.quantity_change) > 0 ? "+" : ""}
                {r.quantity_change}
              </strong>
            </div>
          ))}
          {!recent.data?.rows.length && (
            <p>{recent.error?.message || "No recent movements."}</p>
          )}
        </article>
        <article className="panel">
          <h2>
            Needs attention
            <button onClick={() => go("system_alerts")}>
              All alerts <ArrowRight size={15} />
            </button>
          </h2>
          {alerts.data?.rows.map((r) => (
            <div className="notice" key={r.alert_id}>
              <span className={"badge " + r.severity}>{r.severity}</span>
              <b>{r.alert_title}</b>
              <p>{r.alert_message}</p>
            </div>
          ))}
          {!alerts.data?.rows.length && (
            <p>{alerts.error?.message || "No open alerts."}</p>
          )}
        </article>
      </section>
    </>
  );
}
export default function Workspace({ user }: { user: User }) {
  const client = useQueryClient();
  const [screen, setScreen] = useState("dashboard"),
    [open, setOpen] = useState(""),
    [mobile, setMobile] = useState(false),
    [search, setSearch] = useState(""),
    [warehouse, setWarehouse] = useState(""),
    [profile, setProfile] = useState(false);
  const admin = user.role === "SYSTEM_ADMIN",
    external = user.role === "CLIENT_COMPANY",
    executive = user.role === "EXECUTIVE_MANAGER";
  const home = admin
    ? "User administration"
    : external
      ? "My orders"
      : executive
        ? "Executive overview"
        : "My tasks";
  const menus = groups.map(([title, Icon, list]) => ({
    title,
    Icon,
    items: list ? list.split(" ").filter((t) => user.tables[t]) : user.reports,
  }));
  const group = menus.find((m) => m.items.includes(screen))?.title;
  function go(t: string) {
    location.hash = t;
    setMobile(false);
    setSearch("");
    setProfile(false);
  }
  useEffect(() => {
    function read() {
      const t = location.hash.slice(1);
      const m = menus.find((g) => g.items.includes(t));
      setOpen(m?.title || "");
      setScreen(m ? t : "dashboard");
      window.scrollTo(0, 0);
    }
    read();
    window.addEventListener("hashchange", read);
    return () => window.removeEventListener("hashchange", read);
  }, [user]);
  const report = user.reports.includes(screen);
  const wh = warehouse && !report ? "wh=" + warehouse : "";
  return (
    <div className="shell">
      {mobile && (
        <button
          aria-label="Close menu"
          className="shade"
          onClick={() => setMobile(false)}
        />
      )}
      <aside className={mobile ? "shown" : ""}>
        <div className="brand">
          <img src="/brand.svg" width="115" alt="Nabta" />
          <button
            className="phone"
            onClick={() => setMobile(false)}
            aria-label="Close"
          >
            <X />
          </button>
        </div>
        {!admin && !external && (
          <div className="navsearch">
            <Search size={16} />
            <input
              placeholder="Find a page"
              aria-label="Find a page"
              value={search}
              onChange={(e) => setSearch(e.target.value)}
            />
          </div>
        )}
        <nav>
          <button
            className={screen === "dashboard" ? "active" : ""}
            onClick={() => go("dashboard")}
          >
            <LayoutDashboard /> {home}
          </button>
          {menus.map(({ title, Icon, items }) => {
            const visible = items.filter((t) =>
              label(t).toLowerCase().includes(search.toLowerCase()),
            );
            return visible.length ? (
              <div key={title}>
                <button
                  aria-expanded={!!search || open === title}
                  className={group === title ? "active" : ""}
                  onClick={() => setOpen(title === open ? "" : title)}
                >
                  <Icon />
                  {title}
                  <ChevronDown />
                </button>
                {(search || open === title) &&
                  visible.map((t) => (
                    <button
                      key={t}
                      onClick={() => go(t)}
                      className={"sub " + (screen === t ? "selected" : "")}
                    >
                      {label(t)}
                    </button>
                  ))}
              </div>
            ) : null;
          })}
        </nav>
        <button className="person" onClick={() => setProfile(!profile)}>
          <i>{user.name[0]}</i>
          <div>
            {user.name}
            <small>{label(user.role)}</small>
          </div>
        </button>
      </aside>
      <div className="content">
        <header>
          <button
            aria-label="Menu"
            className="phone"
            onClick={() => setMobile(true)}
          >
            <Menu />
          </button>
          {admin || external ? (
            <b>{label(user.role)}</b>
          ) : (
            <>
              <Warehouse size={18} />
              <select
                disabled={report}
                aria-label="Warehouse"
                value={report ? "" : warehouse}
                onChange={(e) => setWarehouse(e.target.value)}
              >
                <option value="">All warehouses</option>
                {user.warehouses.map((w) => (
                  <option key={w.warehouse_id} value={w.warehouse_id}>
                    {w.warehouse_code}
                  </option>
                ))}
              </select>
            </>
          )}
          <div className="grow" />
          <span className="badge">{user.preview ? "Preview" : "Oracle"}</span>
          {user.tables.system_alerts && (
            <button aria-label="Alerts" onClick={() => go("system_alerts")}>
              <Bell size={19} />
            </button>
          )}
          <button
            className="avatar"
            aria-label="Profile"
            onClick={() => setProfile(!profile)}
          >
            {user.name[0]}
          </button>
        </header>
        {profile && (
          <div className="profile panel">
            <b>{user.email}</b>
            <p>{user.roles.map(label).join(", ") || "No roles assigned"}</p>
            <button
              onClick={async () => {
                await api("/auth/logout", "POST");
                location.replace("/");
                location.reload();
              }}
            >
              <LogOut size={17} /> Sign out
            </button>
          </div>
        )}
        <main className="workspace">
          <div className="heading">
            <div>
              <small>
                {label(user.role)}
                {group ? " / " + group : ""}
              </small>
              <h1>{screen === "dashboard" ? home : label(screen)}</h1>
            </div>
            <button
              className="outline"
              aria-label="Refresh"
              onClick={() => client.invalidateQueries()}
            >
              <RefreshCw size={16} />
              <span>Refresh</span>
            </button>
          </div>
          {screen === "dashboard" ? (
            admin ? (
              <Team />
            ) : external ? (
              <Portal />
            ) : executive ? (
              <Dashboard go={go} wh={wh} />
            ) : (
              <Tasks user={user} wh={wh} go={go} />
            )
          ) : (
            <Records user={user} key={screen + wh} t={screen} wh={wh} go={go} />
          )}
        </main>
      </div>
    </div>
  );
}
