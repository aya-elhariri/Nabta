import os

os.environ["NABTA_MODE"] = "preview"
from backend.db import schema, reports
from backend.access import readonly, scope, admin_tables, global_tables
from backend.workflows import fields, actors, initial
from backend.main import app


def test_catalog():
    assert len(schema) == 56 and len(reports) == 20
    for t, s in schema.items():
        assert set(s["pk"]) <= s["cols"].keys()
        if t not in admin_tables | global_tables:
            assert "123" in scope(t, "123")
        if t in readonly:
            continue
        for k, f in s["cols"].items():
            if f["required"] and not f["auto"]:
                assert (
                    k in fields(t)
                    or k in actors
                    or k
                    in {
                        "password_hash",
                        "expected_quantity",
                        "total_amount",
                        initial.get(t, ("",))[0],
                    }
                ), (t, k)


def test_openapi():
    assert len(app.openapi()["paths"]) >= 10
