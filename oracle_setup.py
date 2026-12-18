"""Local installation into two fresh, dedicated schemas. Never edits the input directory."""

from pathlib import Path
import json, re, secrets, subprocess, sqlite3, datetime as dt
import os, sys
import oracledb

ROOT = Path(__file__).resolve().parent
SRC = ROOT / "04_SQL" / "Warehouse_Project"
DSN = "127.0.0.1:1521/XEPDB1"
SCRIPTS = [
    "01_schema/01_tables.sql",
    "01_schema/02_constraints.sql",
    "01_schema/03_indexes.sql",
    "02_data/01_sample_data.sql",
    "03_queries/reports.sql",
    "04_programming/functions.sql",
    "04_programming/procedures.sql",
    "04_programming/triggers.sql",
    "views and Synonyms(BONUS).sql",
    "R4_DQL_Queries.sql",
]
CAT = json.loads((ROOT / "backend/catalog.json").read_text())[0]


def sqlplus(commands, admin=False):
    container = os.getenv("NABTA_XE_CONTAINER", "wms-xe")
    if not re.fullmatch(r"[A-Za-z0-9][A-Za-z0-9_.-]*", container):
        raise ValueError("Invalid Oracle container name")
    args = (
        []
        if "NABTA_XE_CONTAINER" in os.environ
        else ["wsl.exe", "-d", "WMS-Oracle-XE", "--"]
    )
    args += [
        "docker",
        "exec",
        "-i",
        "-u",
        "oracle",
        container,
        "sqlplus",
        "-s",
        "/ as sysdba" if admin else "/nolog",
    ]
    data = (
        "whenever sqlerror exit failure rollback\nwhenever oserror exit failure rollback\n"
        + commands
        + "\nexit\n"
    )
    r = subprocess.run(args, input=data.encode(), capture_output=True, timeout=120)
    out = (r.stdout + r.stderr).decode(errors="replace")
    issues = re.findall(r"(?:ORA|SP2|PLS)-\d+:[^\n]*", out)
    if r.returncode or issues:
        raise RuntimeError(issues or f"SQLPlus failed with code {r.returncode}")


def prepare(test):
    name = "NABTA_QA" if test else "NABTA"
    path = ROOT / (name.lower() + ".local")
    if path.exists():
        raise SystemExit("Configuration already exists. Installation skipped.")
    owner = name + "_OWNER"
    user = name + "_API"
    secret = lambda: "Nb9" + secrets.token_hex(12)
    config = dict(
        ORACLE_USER=user, ORACLE_PASSWORD=secret(), ORACLE_SCHEMA=owner, ORACLE_DSN=DSN
    )
    password = secret()
    with (ROOT / (name.lower() + "-owner.local")).open("x") as f:
        json.dump(dict(user=owner, password=password), f)
    sqlplus(
        f"""alter session set container=XEPDB1;
 create user {owner} identified by "{password}" quota 128M on users;
 grant create session,create table,create sequence,create procedure,create view,create trigger,create synonym to {owner};
 create user {user} identified by "{config["ORACLE_PASSWORD"]}";
 grant create session to {user};""",
        True,
    )
    with path.open("x") as f:
        json.dump(config, f)
    return name


def owner_conn(name):
    return oracledb.connect(
        **json.loads((ROOT / (name.lower() + "-owner.local")).read_text()), dsn=DSN
    )


def load(name, start=0):
    cfg = json.loads((ROOT / (name.lower() + "-owner.local")).read_text())

    def batch(files):
        if not files:
            return
        print(name, files, flush=True)
        sqlplus(
            "connect "
            + cfg["user"]
            + "/"
            + cfg["password"]
            + "@//"
            + DSN
            + "\nset sqlblanklines on\nset define off\n"
            + "\n".join(
                (SRC / script).read_text(encoding="utf-8-sig") for script in files
            )
        )

    batch(SCRIPTS[start:3])
    if start <= 3:
        seed = (SRC / SCRIPTS[3]).read_text(encoding="utf-8-sig")
        statements = re.findall(
            r"(?ims)^(INSERT INTO.*?\))\s*;[ \t]*(?:--[^\n]*)?$", seed
        )
        assert len(statements) == seed.count("INSERT INTO") == 109
        with owner_conn(name) as c:
            cur = c.cursor()
            for statement in statements:
                cur.execute(statement)
            c.commit()
        print(name, len(statements), "inserts committed", flush=True)
    programs(name)


def programs(name):
    with owner_conn(name) as c:
        cur = c.cursor()
        for file in (SCRIPTS[4], SCRIPTS[8]):
            source = (SRC / file).read_text(encoding="utf-8-sig")
            for command in re.findall(
                r"(?ms)^CREATE OR REPLACE (?:VIEW|SYNONYM)\s+[^;]+", source
            ):
                if "FOR VW_SHIPMENT_DELAY_ANALYSIS" in command:
                    continue
                try:
                    cur.execute(command)
                except oracledb.DatabaseError as e:
                    if (
                        e.args[0].code != 1799
                        or "VIEW VW_SHIPMENT_DELAY_ANALYSIS AS" not in command
                    ):
                        raise
                    cur.execute(command.split(" AS\n", 1)[1]).fetchall()
                    print(
                        "Oracle 21c rejected view DDL, verified original delay SELECT directly"
                    )
        for file in SCRIPTS[5:8]:
            for command in re.findall(
                r"(?ms)^(CREATE OR REPLACE .*?)^/\s*$",
                (SRC / file).read_text(encoding="utf-8-sig"),
            ):
                cur.execute(command)
        for key, statement in json.loads((ROOT / "backend/catalog.json").read_text())[
            1
        ].items():
            if key.startswith("r4_"):
                cur.execute(statement).fetchall()


def populate(name):
    with owner_conn(name) as c:
        cur = c.cursor()
        bad = cur.execute(
            "select name,line,text from user_errors where attribute='ERROR'"
        ).fetchall()
        if bad:
            raise RuntimeError(bad)
        print(
            cur.execute(
                "select object_type,count(*) from user_objects where status='VALID' group by object_type"
            ).fetchall()
        )
        tables = cur.execute("select table_name from user_tables").fetchall()
        assert {t.lower() for (t,) in tables} == set(CAT)
        # Carry existing local accounts and their role assignments across once.
        src = sqlite3.connect((ROOT / "preview.db").as_uri() + "?mode=ro", uri=True)
        src.row_factory = sqlite3.Row
        for t in [
            "employees",
            "roles",
            "permissions",
            "system_users",
            "user_roles",
            "role_permissions",
            "audit_logs",
        ]:
            cols = CAT[t]["cols"]
            keys = CAT[t]["pk"]
            old = {
                tuple(row) for row in cur.execute(f"select {','.join(keys)} from {t}")
            }
            if t == "user_roles":
                for (uid,) in old - {
                    tuple(r) for r in src.execute("select user_role_id from user_roles")
                }:
                    cur.execute(
                        "update user_roles set expires_at=current_timestamp where user_role_id=:target_id",
                        target_id=uid,
                    )
            for r in src.execute("select * from " + t):
                key = tuple(r[k] for k in keys)
                if key in old and t not in ["system_users", "user_roles"]:
                    continue
                values = {
                    k: dt.datetime.fromisoformat(r[k])
                    if r[k] and f["type"] in ("date", "datetime-local")
                    else r[k]
                    for k, f in cols.items()
                }
                if key in old:
                    sets = ",".join(k + "=:" + k for k in cols if k not in keys)
                    cond = " and ".join(k + "=:" + k for k in keys)
                    cur.execute(f"update {t} set {sets} where {cond}", values)
                else:
                    cur.execute(
                        f"insert into {t} ({','.join(cols)}) values ({','.join(':' + k for k in cols)})",
                        values,
                    )
        src.close()
        # The supplied seed uses explicit IDs. Advance sequences without altering DDL.
        for t, k, seq in cur.execute(
            "select table_name,column_name,sequence_name from user_tab_identity_cols"
        ).fetchall():
            top = cur.execute(f"select max({k}) from {t}").fetchone()[0] or 0
            if top > 100000:
                raise ValueError(t)
            while cur.execute(f"select {seq}.nextval from dual").fetchone()[0] < top:
                pass
        c.commit()


def grant(name):
    import os

    os.environ.update(NABTA_MODE="oracle-local", APP_ORIGIN="http://127.0.0.1:3000")
    from backend.access import readonly, editable

    with owner_conn(name) as c:
        cur = c.cursor()
        for obj, kind in cur.execute(
            "select object_name,object_type from user_objects where object_type in ('TABLE','VIEW','PROCEDURE','FUNCTION')"
        ).fetchall():
            t = obj.lower()
            if kind in ("FUNCTION", "PROCEDURE"):
                rights = ["execute"]
            else:
                rights = ["select"]
                if kind == "TABLE":
                    if (
                        t not in readonly
                        or t
                        in "inventory_transactions inventory_balances pick_tasks shipment_items inventory_reservations audit_logs order_status_history".split()
                    ):
                        rights.append("insert")
                    if (
                        t in editable
                        or t
                        in "inventory_balances inventory_reservations purchase_orders purchase_requisitions goods_receipts stock_transfers stock_adjustments cycle_counts sales_orders sales_order_lines pick_tasks shipments delivery_exceptions system_alerts".split()
                    ):
                        rights.append("update")
                    if t == "user_roles":
                        rights.append("delete")
            cur.execute(f"grant {','.join(rights)} on {obj} to {name}_API")


if __name__ == "__main__":
    if any(
        (ROOT / f"{name}{suffix}.local").exists()
        for name in ["nabta", "nabta_qa"]
        for suffix in ["", "-owner"]
    ):
        raise SystemExit("Existing profiles detected. Do not rerun provisioning.")
    if not (ROOT / "preview.db").exists():
        # Only used to generate an initial set of role assignments and local credentials.
        subprocess.run(
            [sys.executable, str(ROOT / "catalog.py"), "--preview"],
            check=True,
            cwd=ROOT,
        )
    for test in [True, False]:
        name = prepare(test)
        load(name)
        populate(name)
        grant(name)
