import os, time, secrets, hashlib, json
from threading import Lock
from fastapi import Request, Response, HTTPException
from pydantic import BaseModel, Field
from argon2 import PasswordHasher
from argon2.exceptions import VerificationError, InvalidHashError
from redis import Redis
from .policy import membership, reads, writes, commands, AD, EX
from .db import preview, schema, reports, require, connect

hasher = PasswordHasher()
local = preview or (
    os.getenv("NABTA_MODE") == "oracle-local"
    and os.getenv("APP_ORIGIN") == "http://127.0.0.1:3000"
)
dummy = hasher.hash(secrets.token_urlsafe())
cache = {} if local else Redis.from_url(os.environ["REDIS_URL"], decode_responses=True)
mutex = Lock()


def session(key, op="get", value=None, ttl=0):
    if not local:
        if op == "add":
            with cache.pipeline() as p:
                return p.incr(key).expire(key, ttl, nx=True).execute()[0]
        if op == "set":
            return cache.setex(key, ttl, value)
        if op == "del":
            return cache.delete(key)
        return cache.get(key)
    with mutex:
        now = time.time()
        for k in list(cache):
            if cache[k][0] < now:
                del cache[k]
        end, previous = cache.get(key, (now + ttl, None))
        if op == "del":
            return cache.pop(key, None)
        if op == "get":
            return previous
        if op == "add":
            value = (previous or 0) + 1
        cache[key] = (end, value)
        return value


cookie = "nabta_preview" if preview else "nabta_xe" if local else "__Host-nabta"


def token(request):
    return (
        "nabta:s:"
        + hashlib.sha256(request.cookies.get(cookie, "").encode()).hexdigest()
    )


class Login(BaseModel):
    email: str = Field(max_length=120)
    password: str = Field(max_length=255)
    remember: bool = False


def login(body: Login, request: Request, response: Response):
    email = body.email.strip().lower()
    require(
        session(
            "nabta:attempt:" + hashlib.sha256(email.encode()).hexdigest(),
            "add",
            ttl=300,
        )
        <= 10,
        "Too many attempts. Wait five minutes.",
        429,
    )
    with connect(True) as db:
        rows = db.rows(
            "select * from system_users where lower(email)=:email", {"email": email}
        )
        u = rows[0] if len(rows) == 1 else {}
        hashed = u.get("password_hash", "")
        try:
            valid = hasher.verify(
                hashed if hashed.startswith("$argon2id$") else dummy, body.password
            )
        except (VerificationError, InvalidHashError):
            valid = False
        require(
            valid and u.get("account_status") == "ACTIVE",
            "Email or password is incorrect.",
            401,
        )
        uid = u["user_id"]
        grant = membership(db, uid)
        require(grant, "Ask your administrator to assign one active role.", 403)
        db.run(
            "update system_users set last_login_at=CURRENT_TIMESTAMP where user_id=:u",
            {"u": uid},
        )
        db.audit(uid, "system_users", uid, "LOGIN")
    session("nabta:attempt:" + hashlib.sha256(email.encode()).hexdigest(), "del")
    raw = secrets.token_urlsafe(40)
    ttl = 1209600 if body.remember else 28800
    session(token(request), "del")
    session(
        "nabta:s:" + hashlib.sha256(raw.encode()).hexdigest(),
        "set",
        json.dumps([uid, grant, hashlib.sha256(hashed.encode()).hexdigest()]),
        ttl,
    )
    response.set_cookie(
        cookie,
        raw,
        httponly=True,
        samesite="strict",
        secure=not local,
        max_age=ttl if body.remember else None,
    )
    return {"ok": True}


def logout(request: Request, response: Response):
    session(token(request), "del")
    response.delete_cookie(cookie, secure=not local, httponly=True, samesite="strict")
    return {"ok": True}


admin_tables = set(
    "system_users user_roles roles permissions role_permissions audit_logs".split()
)
global_tables = set(
    "products product_categories units_of_measure product_uom_conversions suppliers supplier_products inventory_lots customers customer_addresses drivers vehicles carriers delivery_routes route_stops location_types alert_rules employees".split()
)
parents = dict(
    purchase_requisition_lines="purchase_requisitions",
    purchase_order_lines="purchase_orders",
    goods_receipt_lines="goods_receipts",
    stock_adjustment_lines="stock_adjustments",
    stock_transfer_lines="stock_transfers",
    cycle_count_lines="cycle_counts",
    sales_order_lines="sales_orders",
    order_status_history="sales_orders",
    inventory_reservations="sales_orders",
    pick_tasks="sales_orders",
    shipment_items="shipments",
    delivery_schedules="shipments",
    delivery_attempts="shipments",
    proof_of_delivery="shipments",
    tracking_events="shipments",
    shipment_location_updates="shipments",
    delivery_exceptions="shipments",
    notification_dispatches="system_alerts",
)
readonly = set(
    "audit_logs inventory_balances inventory_transactions inventory_reservations pick_tasks proof_of_delivery order_status_history system_alerts notification_dispatches goods_receipt_lines shipment_items".split()
)
editable = global_tables | {
    "warehouses",
    "warehouse_zones",
    "storage_locations",
    "warehouse_staff_assignments",
    "system_users",
    "roles",
    "user_roles",
    "delivery_schedules",
}


def scope(t, ids):
    if t in global_tables or t in admin_tables:
        return "1=1"
    if "warehouse_id" in schema[t]["cols"]:
        return f"warehouse_id in ({ids})"
    if t == "stock_transfers":
        return f"source_warehouse_id in ({ids}) and destination_warehouse_id in ({ids})"
    if t == "storage_locations":
        return f"zone_id in (select zone_id from warehouse_zones where warehouse_id in ({ids}))"
    if t in ("inventory_balances", "inventory_transactions"):
        return f"location_id in (select location_id from storage_locations where {scope('storage_locations', ids)})"
    if t == "system_alerts":
        return f"""(balance_id in (select balance_id from inventory_balances where {scope("inventory_balances", ids)}) or shipment_id in (select shipment_id from shipments where warehouse_id in ({ids})))"""
    p = parents[t]
    k = schema[p]["pk"][0]
    return f"{k} in (select {k} from {p} where {scope(p, ids)})"


def actor(request: Request):
    data = session(token(request))
    require(data, "Sign in to continue.", 401)
    uid, prior, h = json.loads(data)
    with connect() as db:
        u = db.one("system_users", user_id=uid)
        require(
            u["account_status"] == "ACTIVE"
            and hashlib.sha256(u["password_hash"].encode()).hexdigest() == h,
            "Session ended.",
            401,
        )
        grant = membership(db, uid)
        if not grant or grant != prior:
            session(token(request), "del")
            raise HTTPException(401, "Session ended.")
        return Actor(u, grant)


class Actor:
    def __init__(self, u, grant):
        self.id = u["user_id"]
        self.employee = u["employee_id"]
        self.name = u["username"]
        self.email = u["email"]
        _, self.role, self.company, warehouse = grant
        self.roles = [self.role]
        self.ids = {warehouse} if warehouse else set()
        self.all = warehouse is None
        self.admin = self.role == AD

    def visible(self, t):
        return t in reads[self.role]

    def where(self, t, wh=None):
        require(self.visible(t), "Access denied.", 403)
        if wh is not None:
            require(
                wh > 0 and (self.all or wh in self.ids), "Warehouse access denied.", 403
            )
        if t in reports:
            require(self.role == EX and not wh, "Network report only.", 403)
            return "1=1"
        if self.all and not wh:
            return "1=1"
        return scope(t, str(int(wh or next(iter(self.ids)))))

    def can(self, t, wh=None, action=""):
        if not self.visible(t) or (
            wh is not None and not self.all and wh not in self.ids
        ):
            return False
        if action:
            return action in commands.get(self.role, set())
        return t in writes.get(self.role, set())

    def check(self, db, t, row, action=""):
        require(self.can(t, action=action), "Permission denied.", 403)
        if t in global_tables:
            return
        if t in parents:
            p = parents[t]
            k = schema[p]["pk"][0]
            row = db.one(p, **{k: row[k]})
        if "warehouse_id" in row:
            ids = [row["warehouse_id"]]
        elif t == "storage_locations":
            ids = [db.one("warehouse_zones", zone_id=row["zone_id"])["warehouse_id"]]
        elif "source_warehouse_id" in row:
            ids = [row["source_warehouse_id"], row["destination_warehouse_id"]]
        elif t == "system_alerts":
            ids = []
            if row["balance_id"]:
                loc = db.one("inventory_balances", balance_id=row["balance_id"])[
                    "location_id"
                ]
                ids.append(
                    db.one(
                        "warehouse_zones",
                        zone_id=db.one("storage_locations", location_id=loc)["zone_id"],
                    )["warehouse_id"]
                )
            if row["shipment_id"]:
                ids.append(
                    db.one("shipments", shipment_id=row["shipment_id"])["warehouse_id"]
                )
        else:
            ids = []
        require(
            ids and all(self.can(t, w, action) for w in ids),
            "Permission denied for this warehouse.",
            403,
        )
