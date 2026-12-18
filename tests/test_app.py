import secrets
import os, shutil, pytest
from concurrent.futures import ThreadPoolExecutor

os.environ["NABTA_MODE"] = "preview"
from fastapi.testclient import TestClient
from backend.main import app, base
from backend import db, access


TEST_PASSWORD = secrets.token_urlsafe(20)

@pytest.fixture
def api(tmp_path, monkeypatch):
    assert db.preview
    copy = tmp_path / "test.db"
    shutil.copy(db.file, copy)
    monkeypatch.setattr(db, "file", copy)
    access.cache.clear()
    with db.connect(True) as d:
        d.run(
            "update system_users set password_hash=:pwd",
            {"pwd": access.hasher.hash(TEST_PASSWORD)},
        )
    with TestClient(app, headers={"x-nabta": "1"}) as c:
        assert c.get(base + "/auth/me").status_code == 401
        login = c.post(
            base + "/auth/login",
            json={"email": "preview@nabta.local", "password": TEST_PASSWORD},
        )
        assert login.status_code == 200, login.text
        yield c


def send(api, t, key=None, **values):
    r = api.post(base + "/records/" + t, json={"values": values, "key": key or {}})
    assert r.status_code == 200, (t, r.text)
    return r.json().get("key")


def sign(api, role):
    with db.connect() as d:
        email = d.run(
            "select email from system_users join user_roles using(user_id) join roles using(role_id) where role_name=:name",
            {"name": role},
        ).fetchone()[0]
    r = api.post(
        base + "/auth/login", json=dict(email=email, password=TEST_PASSWORD)
    )
    assert r.is_success, r.text
    return api.get(base + "/auth/me").json()


def test_catalog(api):
    from backend.policy import descriptions, CL

    for role in descriptions:
        m = sign(api, role if role != CL else CL + "_1")
        assert m["role"] == role
        for t in [*m["tables"], *m["reports"]]:
            r = api.get(base + "/records/" + t)
            assert r.status_code == 200, (role, t, r.text)
            assert "password_hash" not in r.text
        assert api.get(base + "/team").is_success == (role == "SYSTEM_ADMIN")
        assert api.get(base + "/portal").is_success == (role == CL)
        assert api.get(base + "/dashboard").is_success == (role == "EXECUTIVE_MANAGER")
    sign(api, "EXECUTIVE_MANAGER")
    assert api.get(base + "/records/vw_low_stock_report?fmt=xlsx").content[:2] == b"PK"
    assert api.post(base + "/auth/logout").is_success
    assert api.get(base + "/dashboard").status_code == 401


def test_inbound(api):
    sign(api, "OPERATIONS_MANAGER")
    po = send(api, "purchase_orders", supplier_id=1, warehouse_id=1, po_number="Test")
    send(
        api,
        "purchase_order_lines",
        purchase_order_id=po,
        line_number=1,
        product_id=1,
        ordered_quantity=10,
        unit_price=10,
    )
    send(api, "purchase_orders/open", dict(purchase_order_id=po))
    sign(api, "WAREHOUSE_STAFF")
    g = send(
        api,
        "goods_receipts",
        purchase_order_id=po,
        warehouse_id=1,
        receipt_number="Test",
    )
    for n in (1, 2):
        send(
            api,
            "goods_receipts/receive",
            dict(goods_receipt_id=g),
            line_number=n,
            po_line_number=1,
            destination_location_id=1,
            received_quantity=5,
        )
    send(api, "goods_receipts/finish", dict(goods_receipt_id=g))
    with db.connect() as d:
        assert d.one("inventory_balances", balance_id=1)["quantity_on_hand"] == 210
        assert d.one("purchase_orders", purchase_order_id=po)["po_status"] == "RECEIVED"


def order(api, number, q):
    sid = send(
        api,
        "sales_orders",
        customer_id=1,
        warehouse_id=1,
        shipping_address_id=1,
        order_number=number,
    )
    send(
        api,
        "sales_order_lines",
        sales_order_id=sid,
        line_number=1,
        product_id=1,
        ordered_quantity=q,
        unit_price=2,
    )
    return dict(sales_order_id=sid, line_number=1)


def test_outbound(api):
    sign(api, "OPERATIONS_MANAGER")
    key = order(api, "check", 10)
    send(api, "sales_order_lines/reserve", key, balance_id=1)
    with db.connect() as d:
        task = d.one("pick_tasks", sales_order_id=key["sales_order_id"])
    sign(api, "WAREHOUSE_STAFF")
    send(api, "pick_tasks/pick", dict(pick_task_id=task["pick_task_id"]))
    sign(api, "LOGISTICS_MANAGER")
    ship = send(
        api,
        "shipments",
        sales_order_id=key["sales_order_id"],
        warehouse_id=1,
        shipment_number="Demo",
        carrier_id=1,
    )
    send(api, "shipments/dispatch", dict(shipment_id=ship))
    send(api, "shipments/deliver", dict(shipment_id=ship), recipient_name="Recipient")
    with db.connect() as d:
        b = d.one("inventory_balances", balance_id=1)
        assert (b["quantity_on_hand"], b["quantity_reserved"]) == (190, 40)
        assert d.one("shipments", shipment_id=ship)["shipment_status"] == "DELIVERED"


def test_parallel(api):
    sign(api, "OPERATIONS_MANAGER")
    keys = [order(api, k, 110) for k in ["first", "second"]]
    with ThreadPoolExecutor(2) as pool:
        results = list(
            pool.map(
                lambda key: (
                    api.post(
                        base + "/records/sales_order_lines/reserve",
                        json={"key": key, "values": {"balance_id": 1}},
                    ).status_code
                ),
                keys,
            )
        )
    assert sorted(results) == [200, 409]
    with db.connect() as d:
        assert d.one("inventory_balances", balance_id=1)["quantity_reserved"] == 150


def test_transfer(api):
    with db.connect(True) as d:
        d.run(
            "update user_roles set warehouse_id=null where role_id=(select role_id from roles where role_name='WAREHOUSE_MANAGER')"
        )
    sign(api, "WAREHOUSE_MANAGER")
    key = send(
        api, "stock_transfers", source_warehouse_id=1, destination_warehouse_id=2
    )
    send(
        api,
        "stock_transfer_lines",
        transfer_id=key,
        line_number=1,
        product_id=1,
        source_location_id=1,
        destination_location_id=4,
        quantity_transferred=3,
    )
    send(api, "stock_transfers/execute", dict(transfer_id=key))
    assert (
        api.post(
            base + "/records/stock_transfers/execute",
            json={"key": {"transfer_id": key}},
        ).status_code
        == 409
    )
    with db.connect() as d:
        assert d.one("inventory_balances", balance_id=4)["quantity_on_hand"] == 78
        assert d.one("inventory_balances", balance_id=1)["quantity_on_hand"] == 197


def test_scope(api):
    sign(api, "WAREHOUSE_STAFF")
    for url in [
        "/dashboard?wh=2",
        "/records/roles",
        "/records/vw_low_stock_report",
        "/records/inventory_balances?wh=2&fmt=csv",
    ]:
        assert api.get(base + url).status_code == 403
    assert 4 not in [
        b["balance_id"]
        for b in api.get(base + "/records/inventory_balances").json()["rows"]
    ]


def test_reconcile(api):
    sign(api, "WAREHOUSE_MANAGER")
    cid = send(api, "cycle_counts", warehouse_id=1)
    send(
        api,
        "cycle_count_lines",
        cycle_count_id=cid,
        line_number=1,
        location_id=1,
        product_id=1,
        counted_quantity=199,
    )
    send(api, "cycle_counts/reconcile", dict(cycle_count_id=cid))
    with db.connect() as d:
        assert d.one("inventory_balances", balance_id=1)["quantity_on_hand"] == 199
