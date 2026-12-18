"""One-time local preview upgrade. Never opens Oracle."""

import sqlite3, secrets, json
from pathlib import Path
from argon2 import PasswordHasher
from backend.policy import WM, WS, OM, OS, LM, EX, CL, AD, descriptions

root = Path(__file__).parent


def install(d):
    creds = {}
    ph = PasswordHasher()
    for name, description in descriptions.items():
        if name != CL:
            d.execute(
                "insert or ignore into roles(role_name,role_description) values(?,?)",
                (name, description),
            )
    d.execute(
        "update system_users set employee_id=null where email='preview@nabta.local' and employee_id=1"
    )
    for role, email, emp, wh in [
        (AD, "preview@nabta.local", None, None),
        (WM, "ahmed.mansour@wms-logistics.eg", 1, None),
        (WS, "sara.elsayed@wms-logistics.eg", 2, 1),
        (OM, "omar.farouk@wms-logistics.eg", 3, None),
        (OS, "mona.kamel@wms-logistics.eg", 4, 1),
        (LM, "tarek.hassan@wms-logistics.eg", 5, None),
        (EX, "executive@nabta.local", None, None),
        (CL, "procurement@nileretail.eg", None, None),
        (CL, "supply@deltahospitals.eg", None, None),
    ]:
        row = d.execute(
            "select user_id,password_hash from system_users where email=?", (email,)
        ).fetchone()
        if row and row[1] != "disabled" and role != AD:
            if role == WM:
                d.execute(
                    "update system_users set employee_id=1 where user_id=? and employee_id is null",
                    (row[0],),
                )
            if role == WS:
                d.execute(
                    "update user_roles set role_id=(select role_id from roles where role_name='WAREHOUSE_STAFF') where user_id=? and role_id=2",
                    (row[0],),
                )
            continue
        if role == AD:
            uid = row[0]
        else:
            pwd = secrets.token_urlsafe(13)
            creds[email] = dict(role=role, password=pwd)
            if row:
                uid = row[0]
                d.execute(
                    "update system_users set employee_id=?,password_hash=? where user_id=?",
                    (emp, ph.hash(pwd), uid),
                )
            else:
                uid = d.execute(
                    "insert into system_users(username,email,password_hash,employee_id) values(?,?,?,?)",
                    (email.split("@")[0], email, ph.hash(pwd), emp),
                ).lastrowid
        if role == CL:
            role += "_" + str(
                d.execute(
                    "select customer_id from customers where email=?", (email,)
                ).fetchone()[0]
            )
            d.execute("insert or ignore into roles(role_name) values(?)", (role,))
        d.execute("delete from user_roles where user_id=?", (uid,))
        d.execute(
            "insert into user_roles(user_id,warehouse_id,role_id) select ?,?,role_id from roles where role_name=?",
            (uid, wh, role),
        )
    if creds:
        (root / "accounts.local").write_text(json.dumps(creds, indent=2))


if __name__ == "__main__":
    path = root / "preview.db"
    backup = root / "before-roles.db"
    if not path.exists() or backup.exists():
        raise SystemExit("Expected original preview without prior upgrade")
    with sqlite3.connect(path) as d, sqlite3.connect(backup) as old:
        d.backup(old)
        d.execute("pragma foreign_keys=on")
        install(d)
        assert not d.execute("pragma foreign_key_check").fetchall()
