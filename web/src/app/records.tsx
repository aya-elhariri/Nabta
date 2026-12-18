import { useState, useRef, useEffect } from "react";
import { useQuery, useQueryClient } from "@tanstack/react-query";
import {
  ChevronLeft,
  ChevronRight,
  Plus,
  Search,
  Printer,
  X,
  ArrowUpDown,
  ArrowRight,
} from "lucide-react";
import {
  api,
  url,
  User,
  Result,
  Row,
  Col,
  display,
  label,
  titles,
  createName,
} from "./model";
type Props = { user: User; t: string; wh: string; go: (s: string) => void };
type Dialog = { mode: string; row: Row };
const special: Record<string, string[]> = {
  receive: [
    "line_number",
    "po_line_number",
    "destination_location_id",
    "lot_id",
    "received_quantity",
  ],
  reserve: ["balance_id"],
  deliver: [
    "recipient_name",
    "signature_reference",
    "photo_reference",
    "delivery_notes",
  ],
};
function Lookup({
  name,
  field,
  val,
  user,
  wh,
}: {
  name: string;
  field: Col;
  val: string;
  user: User;
  wh: string;
}) {
  const [search, setSearch] = useState("");
  const t = field.ref!,
    s = user.tables[t];
  const { data, error } = useQuery({
    queryKey: ["lookup", t, wh, search],
    queryFn: () =>
      api<Result>(
        "/records/" +
          t +
          "?size=100&q=" +
          encodeURIComponent(search) +
          "&" +
          (t === "warehouses" ? "" : wh),
      ),
    enabled: !!s,
  });
  if (!s)
    return (
      <input
        type="number"
        required={field.required}
        name={name}
        defaultValue={val}
      />
    );
  const options = data?.rows.map((r) => {
    const text = Object.entries(r)
      .filter(([k]) =>
        /(_name|_number|_code|^sku|username|plate_number|^address_line|^city|^quantity_available|^balance_id)$/.test(
          k,
        ),
      )
      .map(([, v]) => v)
      .join(" · ");
    const id = String(r[s.pk[0]]);
    return (
      <option key={id} value={id}>
        #{id} ·{" "}
        {t === "inventory_balances"
          ? "Product " +
            r.product_id +
            " / location " +
            r.location_id +
            " / available "
          : ""}
        {text || label(t)}
      </option>
    );
  });
  return (
    <>
      {(search || Number(data?.total) > 100) && (
        <input
          type="search"
          aria-label={"Find " + name}
          placeholder="Filter choices"
          value={search}
          onChange={(e) => setSearch(e.target.value)}
        />
      )}
      <select
        name={name}
        required={field.required}
        key={search + String(!!data)}
        defaultValue={val}
      >
        <option value="">
          {error?.message || "Select " + label(name).replace(/ ID$/, "")}
        </option>
        {val && !options?.some((o) => o.props.value === val) && (
          <option value={val}>#{val}</option>
        )}
        {options}
      </select>
    </>
  );
}
export function Editor({
  user,
  t,
  wh,
  go,
  dialog,
  close,
  done,
}: {
  dialog: Dialog;
  close: () => void;
  done: (s: string, id?: number | string) => void;
} & Props) {
  const { mode, row } = dialog;
  const ref = useRef<HTMLDialogElement>(null);
  const [error, setError] = useState(""),
    [busy, setBusy] = useState(false);
  useEffect(() => {
    ref.current?.showModal();
  }, []);
  const s = user.tables[t],
    editing = mode === "edit",
    adding = mode === "create",
    details = mode === "details";
  const fields = adding ? s.create : editing ? s.edit : special[mode] || [];
  const title = details
    ? label(t)
    : adding
      ? createName(t)
      : editing
        ? "Edit " + label(t).toLowerCase()
        : titles[mode] || label(mode);
  const key = s ? Object.fromEntries(s.pk.map((k) => [k, row[k]])) : {};
  return (
    <dialog
      ref={ref}
      onCancel={(e) => {
        e.preventDefault();
        if (!busy) close();
      }}
    >
      <form
        onSubmit={async (e) => {
          e.preventDefault();
          if (busy) return;
          setBusy(true);
          setError("");
          const data = new FormData(e.currentTarget);
          const values = Object.fromEntries(
            [...data].filter(
              ([k, v]) =>
                v !== "" || (editing && k !== "password" && row[k] != null),
            ),
          );
          try {
            const result = await api<{ key?: string | number }>(
              (mode === "revoke" ? "/grants/" : "/records/") +
                t +
                (adding || editing || mode === "revoke" ? "" : "/" + mode),
              editing ? "PATCH" : mode === "revoke" ? "DELETE" : "POST",
              { values, key },
            );
            done(
              title +
                " · Saved" +
                (adding && result.key ? " · #" + result.key : ""),
              result.key,
            );
          } catch (err) {
            setError((err as Error).message);
            setBusy(false);
          }
        }}
      >
        <div className="modalhead">
          <div>
            <small>
              {label(t)} {Object.values(key).filter(Boolean).join(" / ")}
            </small>
            <h2>{title}</h2>
          </div>
          <button
            disabled={busy}
            type="button"
            aria-label="Close dialog"
            onClick={close}
          >
            <X size={20} />
          </button>
        </div>
        {details ? (
          <dl>
            {Object.entries(row).map(([k, v]) => (
              <div key={k}>
                <dt>{label(k)}</dt>
                <dd>{display(v)}</dd>
              </div>
            ))}
          </dl>
        ) : (
          <>
            {!adding && !editing && (
              <p className="summary">
                {mode === "receive"
                  ? "Each line posts stock immediately. Use a new receipt line number for each delivery."
                  : mode === "reserve"
                    ? "Reserve the full line quantity from one matching balance."
                    : title +
                      " for " +
                      Object.entries(key)
                        .map(([k, v]) => label(k) + " #" + v)
                        .join(", ") +
                      "?"}{" "}
              </p>
            )}
            <div className="fields">
              {fields.map((k) => {
                const source =
                  mode === "receive"
                    ? "goods_receipt_lines"
                    : mode === "reserve"
                      ? "inventory_reservations"
                      : mode === "deliver"
                        ? "proof_of_delivery"
                        : t;
                const f: Col = { ...user.tables[source]?.cols[k] };
                if (editing && k === "password") f.required = false;
                if (k === "password") f.type = "password";
                const val = String(
                  row[k] ??
                    (k === "warehouse_id" ? wh.slice(3) : null) ??
                    (f.default &&
                    !["SYSDATE", "CURRENT_TIMESTAMP"].includes(f.default)
                      ? f.default
                      : ""),
                );
                return (
                  <label key={k}>
                    {label(k).replace(/ ID$/, "")}
                    {f.required ? " *" : ""}
                    {f.ref ? (
                      <Lookup
                        name={k}
                        field={f}
                        val={val}
                        user={user}
                        wh={wh}
                      />
                    ) : f.options ? (
                      <select name={k} required={f.required} defaultValue={val}>
                        {f.options.map((x) => (
                          <option key={x} value={x}>
                            {label(x)}
                          </option>
                        ))}
                      </select>
                    ) : (
                      <input
                        name={k}
                        type={k === "email" ? "email" : f.type}
                        step="any"
                        required={f.required}
                        autoComplete={k === "password" ? "new-password" : "off"}
                        defaultValue={
                          f.type === "date"
                            ? val.slice(0, 10)
                            : f.type === "datetime-local"
                              ? val.replace(" ", "T")
                              : val
                        }
                        minLength={k === "password" ? 12 : undefined}
                        maxLength={
                          Number(f.sql?.match(/CHAR\((\d+)\)/)?.[1]) ||
                          undefined
                        }
                      />
                    )}
                  </label>
                );
              })}
            </div>
            {error && <p role="alert">{error}</p>}
            <footer>
              <button
                type="button"
                className="outline"
                disabled={busy}
                onClick={close}
              >
                Cancel
              </button>
              <button disabled={busy} className="primary">
                {busy
                  ? "Saving…"
                  : adding || editing
                    ? adding
                      ? createName(t)
                      : "Save changes"
                    : titles[mode] || label(mode)}
              </button>
            </footer>
          </>
        )}
        {details && s && (
          <footer>
            {Object.entries(user.tables)
              .filter(([n, c]) => n !== t && c.cols[s.pk[0]]?.ref === t)
              .slice(0, 5)
              .map(([n]) => (
                <button
                  className="outline"
                  key={n}
                  type="button"
                  onClick={() => {
                    sessionStorage.setItem(
                      "link:" + n,
                      JSON.stringify([s.pk[0], row[s.pk[0]]]),
                    );
                    go(n);
                  }}
                >
                  {label(n)} <ArrowRight size={14} />
                </button>
              ))}
          </footer>
        )}
      </form>
    </dialog>
  );
}
export default function Records(props: Props) {
  const { t, user, wh } = props,
    s = user.tables[t],
    client = useQueryClient();
  const [linked, setLinked] = useState<[string, string] | null>(() =>
    JSON.parse(sessionStorage.getItem("link:" + t) || "null"),
  );
  useEffect(() => {
    sessionStorage.removeItem("link:" + t);
  }, [t]);
  const [dialog, show] = useState<Dialog | null>(null),
    [page, setPage] = useState(1),
    [q, setQ] = useState(""),
    [sort, setSort] = useState(""),
    [desc, setDesc] = useState(false),
    [since, start] = useState(""),
    [until, end] = useState(""),
    [message, setMessage] = useState("");
  const [product, setProduct] = useState("");
  const hasProduct = s?.cols.product_id?.ref === "products" && !linked;
  const products = useQuery({
    queryKey: ["filter-products"],
    queryFn: () => api<Result>("/records/products?size=200"),
    enabled: hasProduct,
  });
  const query =
    "/records/" +
    t +
    "?" +
    new URLSearchParams({
      q,
      page: String(page),
      sort,
      desc: String(desc),
      since,
      until,
      field: linked?.[0] || (product ? "product_id" : ""),
      value: linked?.[1] || product,
    }) +
    "&" +
    wh;
  const { data, error, isFetching } = useQuery({
    queryKey: ["records", query],
    queryFn: () => api<Result>(query),
    placeholderData: (p) => p,
  });
  const cols = data?.columns || [];
  const actions = (r: Row) =>
    s?.actions[
      String(
        Object.entries(r).find(
          ([k]) => k.endsWith("_status") && !k.startsWith("payment"),
        )?.[1],
      )
    ] || [];
  const actionCol =
    s &&
    (s.edit.length > 0 ||
      Object.keys(s.actions).length > 0 ||
      ["user_roles", "role_permissions"].includes(t));
  return (
    <>
      <div className="tools">
        <label className="navsearch">
          <Search size={17} />
          <input
            aria-label="Search records"
            placeholder="Search records"
            value={q}
            onChange={(e) => {
              setQ(e.target.value);
              setPage(1);
            }}
          />
        </label>
        {hasProduct && (
          <select
            className="outline max-w-52"
            aria-label="Product filter"
            value={product}
            onChange={(e) => {
              setProduct(e.target.value);
              setPage(1);
            }}
          >
            <option value="">All products</option>
            {products.data?.rows.map((r) => (
              <option key={r.product_id} value={String(r.product_id)}>
                {r.sku} · {r.product_name}
              </option>
            ))}
          </select>
        )}
        {data?.date && (
          <>
            <input
              type="date"
              title={"From " + label(data.date)}
              aria-label="From"
              value={since}
              onChange={(e) => {
                start(e.target.value);
                setPage(1);
              }}
            />
            <input
              type="date"
              title={"Through " + label(data.date)}
              aria-label="Through"
              value={until}
              onChange={(e) => {
                end(e.target.value);
                setPage(1);
              }}
            />
          </>
        )}
        <div className="grow" />
        <a className="outline" href={url + query + "&fmt=csv"}>
          CSV
        </a>
        <a className="outline" href={url + query + "&fmt=xlsx"}>
          Excel
        </a>
        <button
          className="outline"
          aria-label="Print"
          onClick={() => window.print()}
        >
          <Printer size={16} />
        </button>
        {!!s?.create.length && (
          <button
            className="primary"
            onClick={() =>
              show({
                mode: "create",
                row: linked ? { [linked[0]]: linked[1] } : {},
              })
            }
          >
            <Plus size={17} />
            {createName(t)}
          </button>
        )}
      </div>
      {linked && (
        <button
          className="outline"
          onClick={() => {
            setLinked(null);
            setPage(1);
          }}
        >
          {label(linked[0])} #{linked[1]} <X size={14} />
        </button>
      )}
      {message && (
        <button className="success" onClick={() => setMessage("")}>
          {message}
          <X size={14} />
        </button>
      )}
      {error && <p role="alert">{error.message}</p>}
      <article className="panel gridbox" aria-busy={isFetching}>
        <div className="scroll">
          <table>
            <thead>
              <tr>
                {cols.map((k) => (
                  <th key={k}>
                    <button
                      disabled={["old_values", "new_values"].includes(k)}
                      onClick={() => {
                        setDesc(sort === k && !desc);
                        setSort(k);
                        setPage(1);
                      }}
                    >
                      {label(k)}
                      {sort === k ? (
                        desc ? (
                          "↓"
                        ) : (
                          "↑"
                        )
                      ) : (
                        <ArrowUpDown size={12} />
                      )}
                    </button>
                  </th>
                ))}
                {actionCol && <th>Actions</th>}
              </tr>
            </thead>
            <tbody>
              {data?.rows.map((r, i) => (
                <tr key={i} onClick={() => show({ mode: "details", row: r })}>
                  {cols.map((k, j) => (
                    <td key={k}>
                      {!j ? (
                        <button className="link">{display(r[k])}</button>
                      ) : k.endsWith("status") || k === "severity" ? (
                        <span className={"badge " + r[k]}>
                          {label(String(r[k]))}
                        </span>
                      ) : (
                        display(r[k])
                      )}
                    </td>
                  ))}
                  {actionCol && (
                    <td onClick={(e) => e.stopPropagation()}>
                      {[
                        ...actions(r),
                        ...(s.edit.length ? ["edit"] : []),
                        ...(["user_roles", "role_permissions"].includes(t)
                          ? ["revoke"]
                          : []),
                      ].map((mode) => (
                        <button
                          key={mode}
                          className="link"
                          onClick={() => show({ mode, row: r })}
                        >
                          {titles[mode] || label(mode)}
                        </button>
                      ))}
                    </td>
                  )}
                </tr>
              ))}
            </tbody>
          </table>
        </div>
        {!data?.rows.length && (
          <p className="empty">
            {isFetching ? "Loading records…" : "No matching records"}
          </p>
        )}
        <footer>
          <span>{data?.total ?? 0} records</span>
          <div className="grow" />
          <button
            aria-label="Previous page"
            disabled={page === 1}
            onClick={() => setPage(page - 1)}
          >
            <ChevronLeft />
          </button>
          Page {page} of {Math.max(1, Math.ceil((data?.total || 0) / 20))}
          <button
            aria-label="Next page"
            disabled={page * 20 >= (data?.total || 0)}
            onClick={() => setPage(page + 1)}
          >
            <ChevronRight />
          </button>
        </footer>
      </article>
      {dialog && (
        <Editor
          {...props}
          dialog={dialog}
          close={() => show(null)}
          done={(msg) => {
            show(null);
            setMessage(msg);
            client.invalidateQueries();
          }}
        />
      )}
    </>
  );
}
