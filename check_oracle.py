"""Write tests are restricted to the local Oracle QA schema."""

from serve_oracle import configure

configure(qa=True)
from oracle_setup import owner_conn
from backend.main import app, base
from backend import db
from fastapi.testclient import TestClient
from argon2 import PasswordHasher
import secrets
from fastapi import HTTPException


# Keep Oracle diagnostic codes visible in the isolated test process.
@app.exception_handler(HTTPException)
async def diagnostics(request, exc):
    from fastapi.responses import JSONResponse

    if exc.__cause__:
        print(request.url.path, str(exc.__cause__), flush=True)
    return JSONResponse({"detail": exc.detail}, exc.status_code)


def run(api):
    code = secrets.token_hex(4)
    password = secrets.token_urlsafe()
    with owner_conn("NABTA_QA") as c:
        cur = c.cursor()
        cur.execute(
            "update system_users set password_hash=:pwd",
            pwd=PasswordHasher().hash(password),
        )
        cur.execute("update user_roles set warehouse_id=null where role_id=1")
        c.commit()

    def call(path, body=None):
        r = api.get(base + path) if body is None else api.post(base + path, json=body)
        assert r.status_code == 200, (path, r.status_code, r.text[:130])
        return r.json()

    def sign(mail):
        call("/auth/login", dict(email=mail, password=password))
        return call("/auth/me")

    def send(t, key=None, **values):
        result = call("/records/" + t, dict(key=key or {}, values=values))
        print(t, "OK", flush=True)
        return result.get("key")

    def balance():
        with db.connect() as d:
            r = d.one("inventory_balances", balance_id=1)
            return r["quantity_on_hand"], r["quantity_reserved"]

    print(call("/health"))
    for mail in [
        "preview@nabta.local",
        "procurement@nileretail.eg",
        "supply@deltahospitals.eg",
        "executive@nabta.local",
        "mona.kamel@wms-logistics.eg",
        "ahmed.mansour@wms-logistics.eg",
        "sara.elsayed@wms-logistics.eg",
        "tarek.hassan@wms-logistics.eg",
        "omar.farouk@wms-logistics.eg",
    ]:
        me = sign(mail)
        print(me["role"], len(me["tables"]), len(me["reports"]), flush=True)
        if me["role"] == "SYSTEM_ADMIN":
            call("/team")
        if me["role"] == "CLIENT_COMPANY":
            call("/portal")
        if me["reports"]:
            call("/dashboard")
        for t in [*me["tables"], *me["reports"]]:
            call("/records/" + t)
    print(
        "functions",
        call("/stock/1?wh=1"),
        call("/convert?product=1&source=3&target=1&qty=2"),
    )
    before, reserved = balance()
    po = send("purchase_orders", supplier_id=1, warehouse_id=1, po_number="QA-" + code)
    send(
        "purchase_order_lines",
        purchase_order_id=po,
        line_number=1,
        product_id=1,
        ordered_quantity=10,
        unit_price=10,
    )
    send("purchase_orders/open", dict(purchase_order_id=po))
    sign("sara.elsayed@wms-logistics.eg")
    g = send(
        "goods_receipts",
        purchase_order_id=po,
        warehouse_id=1,
        receipt_number="GR-" + code,
    )
    for n in (1, 2):
        send(
            "goods_receipts/receive",
            dict(goods_receipt_id=g),
            line_number=n,
            po_line_number=1,
            destination_location_id=1,
            received_quantity=5,
        )
    send("goods_receipts/finish", dict(goods_receipt_id=g))
    assert balance() == (before + 10, reserved)
    sign("ahmed.mansour@wms-logistics.eg")
    tid = send("stock_transfers", source_warehouse_id=1, destination_warehouse_id=2)
    send(
        "stock_transfer_lines",
        transfer_id=tid,
        line_number=1,
        product_id=1,
        source_location_id=1,
        destination_location_id=4,
        quantity_transferred=3,
    )
    send("stock_transfers/execute", dict(transfer_id=tid))
    assert balance() == (before + 7, reserved)
    sign("omar.farouk@wms-logistics.eg")
    sid = send(
        "sales_orders",
        customer_id=1,
        warehouse_id=1,
        shipping_address_id=1,
        order_number="SO-" + code,
    )
    send(
        "sales_order_lines",
        sales_order_id=sid,
        line_number=1,
        product_id=1,
        ordered_quantity=7,
        unit_price=2,
    )
    send(
        "sales_order_lines/reserve",
        dict(sales_order_id=sid, line_number=1),
        balance_id=1,
    )
    assert balance() == (before + 7, reserved + 7)
    sign("sara.elsayed@wms-logistics.eg")
    with db.connect() as d:
        task = d.one("pick_tasks", sales_order_id=sid)
    send("pick_tasks/pick", dict(pick_task_id=task["pick_task_id"]))
    sign("tarek.hassan@wms-logistics.eg")
    ship = send(
        "shipments",
        sales_order_id=sid,
        warehouse_id=1,
        shipment_number="SHP-" + code,
        carrier_id=1,
    )
    send("shipments/dispatch", dict(shipment_id=ship))
    send("shipments/deliver", dict(shipment_id=ship), recipient_name="QA")
    assert balance() == (before, reserved)
    with db.connect() as d:
        assert d.one("sales_orders", sales_order_id=sid)["order_status"] == "DELIVERED"
        assert d.one("proof_of_delivery", shipment_id=ship)["recipient_name"] == "QA"
    sign("ahmed.mansour@wms-logistics.eg")
    cid = send("cycle_counts", warehouse_id=1)
    send(
        "cycle_count_lines",
        cycle_count_id=cid,
        line_number=1,
        location_id=1,
        product_id=1,
        counted_quantity=float(before - 1),
    )
    send("cycle_counts/reconcile", dict(cycle_count_id=cid))
    assert balance() == (before - 1, reserved)
    adj = send("stock_adjustments", warehouse_id=1, adjustment_reason="Count verified")
    send(
        "stock_adjustment_lines",
        adjustment_id=adj,
        line_number=1,
        product_id=1,
        location_id=1,
        quantity_adjusted=1,
    )
    send("stock_adjustments/post", dict(adjustment_id=adj))
    assert balance() == (before, reserved)
    sign("preview@nabta.local")
    member = dict(
        username="qa" + code,
        email=code + "@qa.invalid",
        role="OPERATIONS_STAFF",
        password=password,
        warehouse_id=1,
    )
    uid = call("/team", member)["user_id"]
    call(
        "/team",
        dict(**{**member, "role": "CLIENT_COMPANY"}, user_id=uid, customer_id=2),
    )
    assert sign(member["email"])["role"] == "CLIENT_COMPANY"
    assert api.get(base + "/records/products").status_code == 403
    with owner_conn("NABTA_QA") as c:
        cur = c.cursor()
        for sql, expected in [
            ("update audit_logs set entity_name=entity_name where rownum=1", 20090),
            ("update inventory_transactions set notes=notes where rownum=1", 20091),
            (
                "update stock_transfer_lines set source_location_id=4 where transfer_id=1",
                20031,
            ),
        ]:
            try:
                cur.execute(sql)
            except db.oracledb.DatabaseError as exc:
                assert exc.args[0].code == expected, exc
            else:
                raise AssertionError(expected)
        cur.execute(
            "update inventory_balances set quantity_on_hand=quantity_reserved where balance_id=1"
        )
        assert (
            cur.execute(
                "select count(*) from system_alerts where balance_id=1 and alert_status='OPEN'"
            ).fetchone()[0]
            > 0
        )
        c.rollback()
    print("All four trigger checks passed")
    print("Oracle QA complete", code)


if __name__ == "__main__":
    with TestClient(app, headers={"x-nabta": "1"}) as client:
        run(client)
