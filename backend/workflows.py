"""Business transitions. An Oracle procedure, when used, is always the final write."""

from datetime import datetime
from .db import schema, require, preview, cast
from .access import parents, editable, readonly, hasher

actors = dict(
    created_by="employee",
    requested_by="employee",
    conducted_by="employee",
    received_by="employee",
    recorded_by="id",
    reported_by="id",
)
hidden = (
    set(
        "password_hash last_login_at created_at approved_at approved_by total_amount expected_quantity actual_delivery_at shipped_date".split()
    )
    | actors.keys()
)
initial = dict(
    goods_receipts=("receipt_status", "DRAFT"),
    purchase_orders=("po_status", "DRAFT"),
    sales_orders=("order_status", "PENDING"),
    stock_adjustments=("adjustment_status", "DRAFT"),
    cycle_counts=("count_status", "OPEN"),
    stock_transfers=("transfer_status", "PENDING"),
    purchase_requisitions=("requisition_status", "DRAFT"),
    shipments=("shipment_status", "PREPARING"),
    sales_order_lines=("line_status", "OPEN"),
    delivery_exceptions=("resolution_status", "OPEN"),
)
actions = {
    "purchase_requisitions": {"DRAFT": ["submit"], "SUBMITTED": ["approve", "reject"]},
    "purchase_orders": {"DRAFT": ["open"]},
    "stock_transfers": {"PENDING": ["execute"]},
    "stock_adjustments": {"DRAFT": ["post"]},
    "cycle_counts": {"OPEN": ["reconcile"]},
    "goods_receipts": {"DRAFT": ["receive", "finish"]},
    "sales_order_lines": {"OPEN": ["reserve"]},
    "pick_tasks": {"PENDING": ["pick"], "IN_PROGRESS": ["pick"]},
    "sales_orders": {
        s: ["cancel"] for s in ["PENDING", "CONFIRMED", "ALLOCATED", "PICKING"]
    },
    "shipments": {
        "PREPARING": ["dispatch"],
        **{s: ["deliver"] for s in ["DISPATCHED", "IN_TRANSIT", "OUT_FOR_DELIVERY"]},
    },
    "system_alerts": {"OPEN": ["resolve"], "ACKNOWLEDGED": ["resolve"]},
    "delivery_exceptions": {
        "OPEN": ["resolve"],
        "INVESTIGATING": ["resolve"],
        "ESCALATED": ["resolve"],
    },
}


def fields(t, edit=False):
    cols = schema[t]["cols"]
    keys = [
        k
        for k, f in cols.items()
        if not f["auto"]
        and k not in hidden
        and k != initial.get(t, ("",))[0]
        and not (
            edit and (k in schema[t]["pk"] or ("ref" in f and t != "system_users"))
        )
    ]
    if t == "system_users":
        keys.append("password")
    if t == "shipments" and cols["shipped_date"]["required"]:
        keys.append("shipped_date")
    return keys


def location(db, loc, wh):
    l = db.one("storage_locations", location_id=loc)
    require(
        l["location_status"] not in ("BLOCKED", "MAINTENANCE")
        and db.one("warehouse_zones", zone_id=l["zone_id"])["warehouse_id"] == wh,
        "Location unavailable or outside the selected warehouse.",
    )


def lotcheck(db, p, lot):
    product = db.one("products", product_id=p)
    require(product["product_status"] == "ACTIVE", "Inactive product.")
    require(lot or product["track_lot"] == "N", "Select a product lot.")
    if lot:
        rec = db.one("inventory_lots", lot_id=lot)
        require(
            rec["product_id"] == p
            and rec["lot_status"] == "ACTIVE"
            and (
                not rec["expiry_date"]
                or str(rec["expiry_date"])[:10] >= str(datetime.now().date())
            ),
            "Check lot product, status and expiry.",
        )


def save(db, u, t, data, pk=None):
    require(
        t in schema and t not in readonly and (not pk or t in editable) and u.can(t),
        "Record is protected.",
        403,
    )
    old = db.one(t, True, **pk) if pk else {}
    if old:
        u.check(db, t, old)
    keys = fields(t, bool(pk))
    require(data and set(data) <= set(keys), "Check editable fields.", 422)
    cols = schema[t]["cols"]
    v = {k: cast(x, cols[k]) for k, x in data.items() if k != "password"}
    if t == "system_users" and (not pk or "password" in data):
        pwd = data.get("password")
        require(
            isinstance(pwd, str) and 12 <= len(pwd) <= 255,
            "Use 12 to 255 password characters.",
            422,
        )
        v["password_hash"] = hasher.hash(pwd)
    if not pk:
        for k, a in actors.items():
            if k in cols:
                require(
                    getattr(u, a) is not None, "A linked employee is required.", 403
                )
                v[k] = getattr(u, a)
        if t in initial:
            k, x = initial[t]
            v[k] = x
        if "total_amount" in cols:
            v["total_amount"] = 0
        for k, f in cols.items():
            if f["required"] and not f["auto"] and k != "expected_quantity":
                require(v.get(k) != None, "Missing " + k, 422)
    row = {**old, **v}
    u.check(db, t, row)
    if pk:
        db.update(t, v, **pk)
        db.audit(u.id, t, pk, "UPDATE", old, row)
        return pk
    if t in parents:
        p = parents[t]
        k = schema[p]["pk"][0]
        head = db.one(p, True, **{k: v[k]})
        if t.endswith("_lines"):
            status, start = initial[p]
            require(
                head[status] == start, "This document is no longer open for new lines."
            )
            if "location_id" in v:
                location(db, v["location_id"], head["warehouse_id"])
                lotcheck(db, v["product_id"], v.get("lot_id"))
            if t == "cycle_count_lines":
                bal = balance(db, v["product_id"], v["location_id"], v.get("lot_id"))
                v["expected_quantity"] = bal["quantity_on_hand"] if bal else 0
            if t == "stock_transfer_lines":
                location(db, v["source_location_id"], head["source_warehouse_id"])
                location(
                    db, v["destination_location_id"], head["destination_warehouse_id"]
                )
                lotcheck(db, v["product_id"], v.get("lot_id"))
            if t == "purchase_order_lines" and v.get("requisition_id"):
                req = db.one(
                    "purchase_requisitions", requisition_id=v["requisition_id"]
                )
                require(
                    req["warehouse_id"] == head["warehouse_id"]
                    and req["requisition_status"] == "APPROVED"
                )
                require(
                    db.one(
                        "purchase_requisition_lines",
                        requisition_id=v["requisition_id"],
                        line_number=v.get("requisition_line_number"),
                    )["product_id"]
                    == v["product_id"]
                )
    if t == "sales_orders":
        addr = db.one("customer_addresses", address_id=v["shipping_address_id"])
        require(
            addr["customer_id"] == v["customer_id"]
            and addr["address_type"] != "BILLING",
            "Choose a shipping address belonging to the customer.",
        )
    if t == "goods_receipts":
        po = db.one("purchase_orders", True, purchase_order_id=v["purchase_order_id"])
        require(
            po["warehouse_id"] == v["warehouse_id"]
            and po["po_status"] in ("OPEN", "PARTIALLY_RECEIVED"),
            "Choose an outstanding order in this warehouse.",
        )
    if t == "shipments":
        so = db.one("sales_orders", True, sales_order_id=v["sales_order_id"])
        require(
            so["warehouse_id"] == v["warehouse_id"]
            and so["order_status"] == "PICKING"
            and not db.find("shipments", sales_order_id=v["sales_order_id"]),
            "Pick the order before creating its shipment.",
        )
        if v.get("vehicle_id"):
            require(
                db.one("vehicles", vehicle_id=v["vehicle_id"])["carrier_id"]
                == v["carrier_id"]
            )
    key = db.insert(t, v)
    if t in ("purchase_order_lines", "sales_order_lines"):
        db.run(
            f"update {p} set total_amount=(select sum(ordered_quantity*unit_price) from {t} where {k}=:id) where {k}=:id",
            {"id": v[k]},
        )
    db.audit(u.id, t, key, "INSERT", new=v)
    return key


def balance(db, p, l, lot):
    rows = db.find("inventory_balances", True, product_id=p, location_id=l, lot_id=lot)
    return rows[0] if rows else None


def low(db, bid):
    if not preview:
        return
    b = db.one("inventory_balances", balance_id=bid)
    p = db.one("products", product_id=b["product_id"])
    rules = db.find("alert_rules", rule_type="LOW_STOCK", is_active="Y")
    if (
        rules
        and b["quantity_available"] < p["reorder_level"]
        and not db.find("system_alerts", balance_id=bid, alert_status="OPEN")
    ):
        db.insert(
            "system_alerts",
            dict(
                alert_rule_id=rules[0]["alert_rule_id"],
                balance_id=bid,
                alert_title="Low stock",
                alert_message=p["product_name"],
                severity=rules[0]["severity"],
            ),
        )


def move(db, u, p, l, lot, qty, kind, **source):
    b = balance(db, p, l, lot)
    require(
        qty and (b["quantity_available"] if b else 0) + qty >= 0,
        "Insufficient available inventory.",
    )
    ids = dict(product_id=p, location_id=l, lot_id=lot)
    if b:
        bid = b["balance_id"]
        db.update(
            "inventory_balances",
            dict(
                quantity_on_hand=b["quantity_on_hand"] + qty,
                last_updated_at=datetime.now(),
            ),
            balance_id=bid,
        )
    else:
        bid = db.insert("inventory_balances", dict(**ids, quantity_on_hand=qty))
    db.insert(
        "inventory_transactions",
        dict(
            **ids,
            **source,
            performed_by=u.employee,
            transaction_type=kind,
            quantity_change=qty,
        ),
    )
    low(db, bid)


def status(db, u, so, new):
    key = so["sales_order_id"]
    if so["order_status"] == new:
        return
    db.insert(
        "order_status_history",
        dict(
            sales_order_id=key,
            changed_by=u.id,
            old_status=so["order_status"],
            new_status=new,
        ),
    )
    db.update("sales_orders", dict(order_status=new), sales_order_id=key)


def transition(db, u, t, pk, a, data):
    if t == "sales_order_lines":
        db.one("sales_orders", True, sales_order_id=pk["sales_order_id"])
    row = db.one(t, True, **pk)
    u.check(db, t, row, a)
    require(u.employee, "A linked employee is required.")
    state = initial.get(
        t, ({"pick_tasks": "pick_status", "system_alerts": "alert_status"}.get(t),)
    )[0]
    require(
        a in actions.get(t, {}).get(row.get(state), []),
        "Refresh this record to see available actions.",
    )
    key = next(iter(pk.values()))
    now = datetime.now()
    db.audit(u.id, t, pk, "APPROVE" if a == "approve" else "UPDATE", new={"action": a})

    def update(**values):
        db.update(t, values, **pk)

    def inp(k, optional=False):
        value = cast(
            data.get(k),
            dict(
                type="number",
                sql="NUMBER(14,3)" if k == "received_quantity" else "NUMBER(10)",
            ),
        )
        require(optional and value == None or value and value > 0, "Check " + k, 422)
        return value

    if a == "resolve":
        if t == "system_alerts":
            update(alert_status="RESOLVED", resolved_by=u.id, resolved_at=now)
        else:
            update(resolution_status="RESOLVED", resolved_at=now)
    elif a in (
        "open",
        "submit",
        "approve",
        "reject",
        "post",
        "execute",
        "reconcile",
        "finish",
    ):
        lines = db.find(t[:-1] + "_lines", True, **pk)
        require(lines, "Add at least one line first.")
        if a == "finish":
            update(receipt_status="COMPLETED")
        elif a == "open":
            update(po_status="OPEN")
        elif a in ("submit", "approve", "reject"):
            update(
                requisition_status={
                    "submit": "SUBMITTED",
                    "approve": "APPROVED",
                    "reject": "REJECTED",
                }[a]
            )
        elif a == "execute":
            for x in lines:
                p, l, d, lot, q = [
                    x[k]
                    for k in "product_id source_location_id destination_location_id lot_id quantity_transferred".split()
                ]
                location(db, l, row["source_warehouse_id"])
                location(db, d, row["destination_warehouse_id"])
                lotcheck(db, p, lot)
                if preview:
                    move(db, u, p, l, lot, -q, "TRANSFER_OUT", **pk)
                    move(db, u, p, d, lot, q, "TRANSFER_IN", **pk)
            if preview:
                update(transfer_status="COMPLETED")
            else:
                db.call("sp_execute_stock_transfer", key, u.employee)
        else:
            adj = key if a == "post" else None
            for x in lines:
                p, l, lot = x["product_id"], x["location_id"], x["lot_id"]
                location(db, l, row["warehouse_id"])
                lotcheck(db, p, lot)
                if a == "reconcile":
                    b = balance(db, p, l, lot)
                    require(
                        x["expected_quantity"] == (b["quantity_on_hand"] if b else 0),
                        "Stock changed. Start a new count.",
                    )
                    q = x["discrepancy_quantity"]
                    if not q:
                        continue
                    if not adj:
                        adj = db.insert(
                            "stock_adjustments",
                            dict(
                                warehouse_id=row["warehouse_id"],
                                created_by=u.employee,
                                adjustment_reason=f"Cycle count {key}",
                            ),
                        )
                    db.insert(
                        "stock_adjustment_lines",
                        dict(
                            adjustment_id=adj,
                            line_number=x["line_number"],
                            product_id=p,
                            location_id=l,
                            lot_id=lot,
                            quantity_adjusted=q,
                        ),
                    )
                else:
                    q = x["quantity_adjusted"]
                move(db, u, p, l, lot, q, "ADJUSTMENT", adjustment_id=adj)
            if adj:
                db.update(
                    "stock_adjustments",
                    dict(
                        adjustment_status="POSTED",
                        approved_by=u.employee,
                        approved_at=now,
                    ),
                    adjustment_id=adj,
                )
            if a == "reconcile":
                update(count_status="RECONCILED")
    elif a == "receive":
        po = row["purchase_order_id"]
        order = db.one("purchase_orders", True, purchase_order_id=po)
        require(
            order["po_status"] in ("OPEN", "PARTIALLY_RECEIVED")
            and order["warehouse_id"] == row["warehouse_id"]
        )
        n, ln, l, lot, q = (
            inp("line_number"),
            inp("po_line_number"),
            inp("destination_location_id"),
            inp("lot_id", True),
            inp("received_quantity"),
        )
        location(db, l, row["warehouse_id"])
        lines = db.find("purchase_order_lines", True, purchase_order_id=po)
        outstanding = {x["line_number"]: x["ordered_quantity"] for x in lines}
        for x in db.find("goods_receipt_lines", purchase_order_id=po):
            outstanding[x["po_line_number"]] -= x["received_quantity"]
        require(
            q <= outstanding.get(ln, 0), "Quantity exceeds the outstanding order line."
        )
        outstanding[ln] -= q
        p = next(x["product_id"] for x in lines if x["line_number"] == ln)
        lotcheck(db, p, lot)
        db.update(
            "purchase_orders",
            dict(
                po_status="PARTIALLY_RECEIVED"
                if any(outstanding.values())
                else "RECEIVED"
            ),
            purchase_order_id=po,
        )
        if preview:
            db.insert(
                "goods_receipt_lines",
                dict(
                    **pk,
                    line_number=n,
                    purchase_order_id=po,
                    po_line_number=ln,
                    destination_location_id=l,
                    lot_id=lot,
                    received_quantity=q,
                ),
            )
            move(db, u, p, l, lot, q, "RECEIPT", **pk)
        else:
            db.call("sp_receive_goods_line", key, n, po, ln, l, lot, q, u.employee)
    elif a == "reserve":
        so = db.one("sales_orders", True, sales_order_id=key)
        require(so["order_status"] in ("PENDING", "CONFIRMED", "ALLOCATED", "PICKING"))
        bid = inp("balance_id")
        b = db.one("inventory_balances", True, balance_id=bid)
        q = row["ordered_quantity"]
        location(db, b["location_id"], so["warehouse_id"])
        lotcheck(db, b["product_id"], b["lot_id"])
        require(
            b["product_id"] == row["product_id"] and q <= b["quantity_available"],
            "Choose a matching balance covering the entire line.",
        )
        ln = pk["line_number"]
        db.insert(
            "pick_tasks",
            dict(
                sales_order_id=key,
                order_line_number=ln,
                source_location_id=b["location_id"],
                lot_id=b["lot_id"],
                assigned_to=u.employee,
                quantity_to_pick=q,
            ),
        )
        if so["order_status"] != "PICKING":
            status(db, u, so, "ALLOCATED")
        if preview:
            db.update(
                "inventory_balances",
                dict(quantity_reserved=b["quantity_reserved"] + q),
                balance_id=bid,
            )
            db.insert(
                "inventory_reservations",
                dict(
                    sales_order_id=key,
                    order_line_number=ln,
                    balance_id=bid,
                    reserved_quantity=q,
                ),
            )
            update(line_status="RESERVED")
            low(db, bid)
        else:
            db.call("sp_reserve_order_stock", key, ln, bid, q)
    elif a == "pick":
        sid = row["sales_order_id"]
        ln = row["order_line_number"]
        so = db.one("sales_orders", True, sales_order_id=sid)
        require(so["order_status"] in ("ALLOCATED", "PICKING"))
        r = db.one(
            "inventory_reservations",
            True,
            sales_order_id=sid,
            order_line_number=ln,
            reservation_status="ACTIVE",
        )
        require(r["reserved_quantity"] == row["quantity_to_pick"])
        db.update(
            "inventory_reservations",
            dict(reservation_status="PICKED"),
            reservation_id=r["reservation_id"],
        )
        db.update(
            "sales_order_lines",
            dict(line_status="PICKED"),
            sales_order_id=sid,
            line_number=ln,
        )
        update(
            pick_status="COMPLETED",
            quantity_picked=row["quantity_to_pick"],
            completed_at=now,
        )
        status(db, u, so, "PICKING")
    elif a in ("cancel", "dispatch"):
        sid = row["sales_order_id"]
        so = db.one("sales_orders", True, sales_order_id=sid)
        ship = a == "dispatch"
        if ship:
            require(
                so["order_status"] == "PICKING"
                and so["warehouse_id"] == row["warehouse_id"]
            )
        else:
            require(
                not db.find("shipments", sales_order_id=sid),
                "An associated shipment exists.",
            )
        lines = db.find("sales_order_lines", True, sales_order_id=sid)
        require(lines or not ship)
        for line in lines:
            ln = line["line_number"]
            res = [
                r
                for r in db.find(
                    "inventory_reservations",
                    True,
                    sales_order_id=sid,
                    order_line_number=ln,
                )
                if r["reservation_status"] in ("ACTIVE", "PICKED")
            ]
            if ship:
                require(
                    line["line_status"] == "PICKED"
                    and len(res) == 1
                    and res[0]["reservation_status"] == "PICKED"
                    and res[0]["reserved_quantity"] == line["ordered_quantity"],
                    "Pick every order line before dispatch.",
                )
            for r in res:
                bid = r["balance_id"]
                b = db.one("inventory_balances", True, balance_id=bid)
                q = r["reserved_quantity"]
                require(
                    b["product_id"] == line["product_id"]
                    and b["quantity_reserved"] >= q
                )
                location(db, b["location_id"], so["warehouse_id"])
                db.update(
                    "inventory_balances",
                    dict(quantity_reserved=b["quantity_reserved"] - q),
                    balance_id=bid,
                )
                db.update(
                    "inventory_reservations",
                    dict(reservation_status="RELEASED" if ship else "CANCELLED"),
                    reservation_id=r["reservation_id"],
                )
                if ship:
                    lotcheck(db, b["product_id"], b["lot_id"])
                    move(
                        db,
                        u,
                        b["product_id"],
                        b["location_id"],
                        b["lot_id"],
                        -q,
                        "SHIPMENT",
                        **pk,
                    )
                    db.insert(
                        "shipment_items",
                        dict(
                            **pk,
                            item_line_number=ln,
                            sales_order_id=sid,
                            order_line_number=ln,
                            lot_id=b["lot_id"],
                            shipped_quantity=q,
                        ),
                    )
            db.update(
                "sales_order_lines",
                dict(line_status="SHIPPED" if ship else "CANCELLED"),
                sales_order_id=sid,
                line_number=ln,
            )
        if ship:
            update(shipment_status="DISPATCHED", shipped_date=now)
        else:
            db.run(
                "update pick_tasks set pick_status='CANCELLED' where sales_order_id=:id",
                {"id": sid},
            )
        status(db, u, so, "SHIPPED" if ship else "CANCELLED")
    elif a == "deliver":
        values = {
            k: cast(data.get(k), schema["proof_of_delivery"]["cols"][k])
            for k in [
                "recipient_name",
                "signature_reference",
                "photo_reference",
                "delivery_notes",
            ]
        }
        require(
            values["recipient_name"] and not db.find("proof_of_delivery", **pk),
            "Provide a recipient for an undelivered shipment.",
        )
        so = db.one("sales_orders", True, sales_order_id=row["sales_order_id"])
        require(
            so["warehouse_id"] == row["warehouse_id"]
            and so["order_status"] == "SHIPPED"
        )
        status(db, u, so, "DELIVERED")
        if preview:
            db.insert("proof_of_delivery", dict(**pk, **values, delivered_at=now))
            update(shipment_status="DELIVERED")
            schedules = db.find("delivery_schedules", **pk)
            if schedules:
                db.update(
                    "delivery_schedules",
                    dict(actual_delivery_at=now, schedule_status="COMPLETED"),
                    schedule_id=max(schedules, key=lambda x: x["revision_number"])[
                        "schedule_id"
                    ],
                )
        else:
            db.call("sp_confirm_shipment_delivery", key, *values.values())
