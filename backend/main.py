import os, io, csv, re
from contextlib import asynccontextmanager
from typing import Literal
from fastapi import FastAPI, Depends, Request, Response, Query
from fastapi.responses import JSONResponse
from fastapi.exceptions import RequestValidationError
from pydantic import BaseModel, Field
from openpyxl import Workbook
from . import db as storage
from .team import router
from .policy import EX, descriptions
from .db import schema, reports, preview, require, connect, cast
from .access import actor, login, logout, readonly, editable, scope
from .workflows import fields, actions, save, transition


@asynccontextmanager
async def lifespan(app):
    storage.initialize()
    yield
    if storage.pool:
        storage.pool.close()


app = FastAPI(title="Nabta WMS", lifespan=lifespan)
base = "/api/v1"
app.include_router(router, prefix=base)


@app.middleware("http")
async def safety(request: Request, call_next):
    if request.method != "GET":
        if request.headers.get("x-nabta") != "1" or request.headers.get(
            "origin"
        ) not in (None, os.getenv("APP_ORIGIN", "http://127.0.0.1:3000")):
            return JSONResponse({"detail": "Invalid request origin."}, 403)
    res = await call_next(request)
    res.headers["Cache-Control"] = "no-store"
    res.headers["X-Content-Type-Options"] = "nosniff"
    return res


@app.exception_handler(RequestValidationError)
async def invalid(request, exc):
    return JSONResponse({"detail": "Check the request fields."}, 422)


app.post(base + "/auth/login")(login)
app.post(base + "/auth/logout")(logout)


@app.get(base + "/health")
def health():
    with connect() as db:
        if preview:
            return dict(ready=True, preview=True, database="SQLite")
        service, version = db.run(
            "select sys_context('USERENV','CON_NAME'),version from product_component_version where product like 'Oracle Database%'"
        ).fetchone()
        db.run("select 1 from warehouses where rownum=1").fetchone()
        return dict(
            ready=True,
            preview=False,
            database="Oracle",
            service=service,
            version=version,
        )


@app.get(base + "/auth/me")
def me(u=Depends(actor)):
    tables = {}
    for t, s in schema.items():
        if not u.visible(t):
            continue
        cols = {k: v for k, v in s["cols"].items() if k != "password_hash"}
        if t == "system_users":
            cols["password"] = dict(type="password", required=True)
        tables[t] = dict(
            cols=cols,
            pk=s["pk"],
            create=fields(t) if t not in readonly and u.can(t) else [],
            edit=fields(t, True) if t in editable and u.can(t) else [],
            actions={
                k: [a for a in v if u.can(t, action=a)]
                for k, v in actions.get(t, {}).items()
            },
        )
    with connect() as db:
        wh = (
            []
            if not u.visible("warehouses")
            else db.rows(
                "select warehouse_id,warehouse_name,warehouse_code from warehouses where "
                + u.where("warehouses")
                + " order by warehouse_id"
            )
        )
    return dict(
        name=u.name,
        email=u.email,
        roles=u.roles,
        tables=tables,
        reports=list(reports) if u.role == EX else [],
        role=u.role,
        summary=descriptions[u.role],
        warehouses=wh,
        preview=preview,
    )


class Change(BaseModel):
    values: dict = Field(default_factory=dict)
    key: dict = Field(default_factory=dict)


def primary(t, key):
    require(
        t in schema and set(key) == set(schema[t]["pk"]),
        "Invalid record identifier.",
        422,
    )
    return {k: cast(key[k], schema[t]["cols"][k]) for k in schema[t]["pk"]}


@app.post(base + "/records/{t}")
def create(t: str, body: Change, u=Depends(actor)):
    with connect(True) as db:
        return {"key": save(db, u, t, body.values)}


@app.patch(base + "/records/{t}")
def edit(t: str, body: Change, u=Depends(actor)):
    with connect(True) as db:
        return {"key": save(db, u, t, body.values, primary(t, body.key))}


@app.post(base + "/records/{t}/{action}")
def command(t: str, action: str, body: Change, u=Depends(actor)):
    require(t in actions and u.can(t, action=action), "Permission denied.", 403)
    with connect(True) as db:
        transition(db, u, t, primary(t, body.key), action, body.values)
    return {"ok": True}


def export(rows, cols, fmt, t):
    def cell(v):
        return (
            "'" + v
            if isinstance(v, str) and v.lstrip().startswith(("=", "+", "-", "@"))
            else v
        )

    data = [cols] + [[cell(r[k]) for k in cols] for r in rows]
    if fmt == "csv":
        stream = io.StringIO()
        csv.writer(stream).writerows(data)
        content = stream.getvalue().encode("utf-8-sig")
        mime = "text/csv"
    else:
        book = Workbook(write_only=True)
        sheet = book.create_sheet("Nabta")
        for r in data:
            sheet.append(r)
        stream = io.BytesIO()
        book.save(stream)
        content = stream.getvalue()
        mime = "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
    return Response(
        content,
        media_type=mime,
        headers={"Content-Disposition": f'attachment; filename="{t}.{fmt}"'},
    )


@app.get(base + "/records/{t}")
def records(
    t: str,
    wh: int | None = None,
    q: str = Query("", max_length=100),
    sort: str = "",
    desc: bool = False,
    page: int = Query(1, ge=1),
    size: int = Query(20, ge=1, le=200),
    field: str = "",
    value: str = "",
    since: str = "",
    until: str = "",
    fmt: Literal["csv", "xlsx"] | None = None,
    u=Depends(actor),
):
    where = u.where(t, wh)
    with connect(bool(fmt)) as db:
        if t in reports:
            src = "(" + reports[t] + ") report_data"
            cols = [
                d[0].lower()
                for d in db.run("select * from " + src + " where 1=0").description
            ]
        else:
            src = t
            cols = [k for k in schema[t]["cols"] if k != "password_hash"]
        require(
            all(re.fullmatch("[a-z][a-z0-9_]*", k) for k in cols),
            "Report needs named columns.",
        )
        b = {}
        if field:
            require(field in cols, "Unknown filter.", 422)
            where += " and " + field + "=:filter_value"
            b["filter_value"] = value
        if q:
            search = [k for k in cols if k not in ("new_values", "old_values")]
            where += (
                " and (" + " or ".join(f"lower({k}) like :term" for k in search) + ")"
            )
            b["term"] = "%" + q.lower() + "%"
        date = next(
            (k for k in cols if k.endswith(("_at", "_date", "_timestamp"))), None
        )
        for op, x, n in [(">=", since, "lo"), ("<", until, "hi")]:
            if date and x:
                import datetime

                try:
                    d = datetime.date.fromisoformat(x) + datetime.timedelta(
                        days=int(n == "hi")
                    )
                except ValueError:
                    require(False, "Invalid date.", 422)
                where += f" and {date}{op}:{n}"
                b[n] = str(d) if preview else d
        total = db.run(f"select count(*) from {src} where {where}", b).fetchone()[0]
        if fmt:
            require(total <= 10000, "Filter the export to 10,000 rows or fewer.")
        require(not sort or sort in cols, "Invalid sort field.", 422)
        order = sort or cols[0]
        require(
            order not in ("old_values", "new_values"),
            "Cannot sort audit snapshots.",
            422,
        )
        limit = 10000 if fmt else size
        offset = 0 if fmt else (page - 1) * size
        clause = (
            f"limit {limit} offset {offset}"
            if preview
            else f"offset {offset} rows fetch next {limit} rows only"
        )
        tie = "".join("," + k for k in schema.get(t, {}).get("pk", []) if k != order)
        rows = db.rows(
            f"select {','.join(cols)} from {src} where {where} order by {order} {'desc' if desc else 'asc'}{tie} {clause}",
            b,
        )
        if fmt:
            db.audit(u.id, t, "export", "EXPORT")
            return export(rows, cols, fmt, t)
        return dict(rows=rows, total=total, columns=cols, date=date)


@app.get(base + "/dashboard")
def dashboard(wh: int | None = None, u=Depends(actor)):
    require(u.role == EX, "Executive reporting only.", 403)
    with connect() as db:

        def count(t, extra="1=1"):
            return db.run(
                f"select count(*) from {t} where " + u.where(t, wh) + " and " + extra
            ).fetchone()[0]

        locations = u.where("inventory_balances", wh)
        stock = db.rows(
            f"""select p.product_name,p.sku,m.uom_code,sum(b.quantity_available) available_qty,sum(b.quantity_reserved) reserved_qty from (select * from inventory_balances where {locations}) b join products p on p.product_id=b.product_id join units_of_measure m on m.uom_id=p.base_uom_id group by p.product_name,p.sku,m.uom_code order by available_qty desc"""
        )
        whs = db.rows(
            "select warehouse_id,warehouse_name,total_capacity from warehouses where "
            + u.where("warehouses", wh)
            + " order by warehouse_id"
        )
        for w in whs:
            wid = int(w["warehouse_id"])
            if preview:
                used = (
                    db.run(
                        "select sum(quantity_on_hand) from inventory_balances where "
                        + scope("inventory_balances", str(wid))
                    ).fetchone()[0]
                    or 0
                )
                w["utilization"] = round(used * 100 / w["total_capacity"], 2)
            else:
                w["utilization"] = db.c.cursor().callfunc(
                    "fn_get_warehouse_utilization", float, [wid]
                )
        return dict(
            products=count("products"),
            orders=count(
                "sales_orders", "order_status not in ('DELIVERED','CANCELLED')"
            ),
            shipments=count(
                "shipments", "shipment_status not in ('DELIVERED','RETURNED')"
            ),
            alerts=count("system_alerts", "alert_status='OPEN'"),
            stock=stock[:8],
            capacity=whs,
        )


@app.get(base + "/stock/{product}")
def available(product: int, wh: int, u=Depends(actor)):
    where = u.where("inventory_balances", wh)
    with connect() as db:
        qty = (
            db.run(
                "select sum(quantity_available) from inventory_balances where "
                + where
                + " and product_id=:p",
                {"p": product},
            ).fetchone()[0]
            if preview
            else db.c.cursor().callfunc("fn_get_available_stock", float, [product, wh])
        )
        return {"available": qty or 0}


@app.get(base + "/convert")
def convert(
    product: int, source: int, target: int, qty: float = Query(gt=0), u=Depends(actor)
):
    require(u.visible("products"), "Access denied.", 403)
    with connect() as db:
        if not preview:
            return {
                "quantity": db.c.cursor().callfunc(
                    "fn_convert_uom_quantity", float, [product, source, target, qty]
                )
            }
        if source == target:
            return {"quantity": qty}
        for x in db.find("product_uom_conversions", product_id=product):
            f = x["conversion_factor"]
            if (source, target) == (x["from_uom_id"], x["to_uom_id"]):
                return {"quantity": round(qty * f, 3)}
            if (target, source) == (x["from_uom_id"], x["to_uom_id"]):
                return {"quantity": round(qty / f, 3)}
        require(False, "No matching conversion.")
