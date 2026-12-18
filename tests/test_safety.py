from .test_app import TEST_PASSWORD, api, order, send, base, db, sign


def test_invalid_access(api):
    for t in (
        "inventory_balances",
        "inventory_transactions",
        "audit_logs",
        "goods_receipt_lines",
        "pick_tasks",
        "shipment_items",
    ):
        assert (
            api.post(
                base + "/records/" + t, json={"values": {"quantity_on_hand": 7}}
            ).status_code
            == 403
        )
    assert api.get(base + "/records/products?sort=unknown").status_code == 403
    assert (
        api.post(
            base + "/auth/logout", headers={"origin": "https://other.invalid"}
        ).status_code
        == 403
    )
    assert (
        api.post(
            base + "/auth/login",
            json={"email": "preview@nabta.local", "password": "wrong"},
        ).status_code
        == 401
    )


def test_cancel_and_release(api):
    sign(api, "OPERATIONS_MANAGER")
    key = order(api, "cancel", 12)
    send(api, "sales_order_lines/reserve", key, balance_id=1)
    send(api, "sales_orders/cancel", dict(sales_order_id=key["sales_order_id"]))
    with db.connect() as d:
        assert d.one("inventory_balances", balance_id=1)["quantity_reserved"] == 40
        assert (
            d.one("pick_tasks", sales_order_id=key["sales_order_id"])["pick_status"]
            == "CANCELLED"
        )


def test_atomic_transfer(api):
    with db.connect(True) as d:
        d.run(
            "update user_roles set warehouse_id=null where role_id=(select role_id from roles where role_name='WAREHOUSE_MANAGER')"
        )
    sign(api, "WAREHOUSE_MANAGER")
    tid = send(
        api, "stock_transfers", source_warehouse_id=1, destination_warehouse_id=2
    )
    for n, q in enumerate([10, 500], 1):
        send(
            api,
            "stock_transfer_lines",
            transfer_id=tid,
            line_number=n,
            product_id=1,
            source_location_id=1,
            destination_location_id=4,
            quantity_transferred=q,
        )
    r = api.post(
        base + "/records/stock_transfers/execute", json={"key": {"transfer_id": tid}}
    )
    assert r.status_code == 409
    with db.connect() as d:
        assert d.one("inventory_balances", balance_id=1)["quantity_on_hand"] == 200
        assert not d.find("inventory_transactions", transfer_id=tid)


def test_session_revocation(api):
    with db.connect(True) as d:
        d.run("update roles set is_active='N' where role_name='SYSTEM_ADMIN'")
    assert api.get(base + "/auth/me").status_code == 401
    assert api.get(base + "/dashboard").status_code == 401


def test_user_admin(api):
    assert api.post(
        base + "/team",
        json=dict(
            username="limited",
            email="limited@example.org",
            password="example-only-123",
            role="WAREHOUSE_STAFF",
            warehouse_id=1,
        ),
    ).is_success
    assert api.post(
        base + "/auth/login",
        json={"email": "limited@example.org", "password": "example-only-123"},
    ).is_success
    assert api.get(base + "/records/audit_logs").status_code == 403
    assert (
        api.post(
            base + "/records/stock_transfers",
            json={"values": {"source_warehouse_id": 1, "destination_warehouse_id": 2}},
        ).status_code
        == 403
    )
    assert (
        api.post(
            base + "/records/roles", json={"values": {"role_name": "Forbidden"}}
        ).status_code
        == 403
    )


def test_edit(api):
    sign(api, "OPERATIONS_MANAGER")
    p = send(api, "product_categories", category_name="New item")
    assert api.patch(
        base + "/records/product_categories",
        json={"values": {"category_name": "Edited"}, "key": {"category_id": p}},
    ).is_success
    assert api.get(base + "/records/product_categories?q=Edited").json()["total"] == 1


def test_requests(api):
    sign(api, "OPERATIONS_MANAGER")
    rid = send(api, "purchase_requisitions", warehouse_id=1)
    key = dict(requisition_id=rid)
    send(
        api,
        "purchase_requisition_lines",
        **key,
        product_id=1,
        line_number=1,
        requested_quantity=5,
        needed_by_date="2027-12-25",
    )
    send(api, "purchase_requisitions/submit", key)
    send(api, "purchase_requisitions/approve", key)
    with db.connect() as d:
        assert d.one("purchase_requisitions", **key)["requisition_status"] == "APPROVED"


def test_isolation(api):
    assert not api.get(base + "/auth/me").json()["tables"]
    for t in [
        "inventory_balances",
        "products",
        "sales_orders",
        "audit_logs",
        "system_users",
        "user_roles",
    ]:
        assert api.get(base + "/records/" + t).status_code == 403
    for company in [1, 2]:
        sign(api, "CLIENT_COMPANY_" + str(company))
        data = api.get(base + "/portal").json()
        assert [o["order_number"] for o in data["orders"]] == [f"SO-2026-000{company}"]
        assert api.get(base + "/records/sales_orders?fmt=csv").status_code == 403
        assert (
            api.post(
                base + "/records/shipments/dispatch", json={"key": {"shipment_id": 1}}
            ).status_code
            == 403
        )
    sign(api, "OPERATIONS_STAFF")
    assert (
        api.post(
            base + "/records/purchase_requisitions/approve",
            json={"key": {"requisition_id": 1}},
        ).status_code
        == 403
    )
    sign(api, "EXECUTIVE_MANAGER")
    assert api.post(base + "/records/sales_orders", json={}).status_code == 403


def test_reassign(api):
    from fastapi.testclient import TestClient
    from backend.main import app

    with TestClient(app, headers={"x-nabta": "1"}) as other:
        sign(other, "OPERATIONS_MANAGER")
        r = api.post(
            base + "/team",
            json=dict(
                username="ofarouk",
                email="omar.farouk@wms-logistics.eg",
                user_id=3,
                role="CLIENT_COMPANY",
                customer_id=2,
            ),
        )
        assert r.is_success, r.text
        assert other.get(base + "/auth/me").status_code == 401
        assert other.post(
            base + "/auth/login",
            json=dict(
                email="omar.farouk@wms-logistics.eg", password=TEST_PASSWORD
            ),
        ).is_success
        assert other.get(base + "/auth/me").json()["role"] == "CLIENT_COMPANY"
        assert other.get(base + "/records/products").status_code == 403
