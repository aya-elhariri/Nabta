import os, sqlite3, json, re, datetime as dt
from contextlib import contextmanager
from pathlib import Path
from decimal import Decimal, InvalidOperation
from fastapi import HTTPException
import oracledb

root = Path(__file__).resolve().parent
schema, reports = json.loads((root / "catalog.json").read_text())
preview = os.getenv("NABTA_MODE") == "preview"
file = root.parent / "preview.db"
pool = None
if not preview:
    reports["vw_shipment_delay_analysis"] = json.loads(
        (root / "delay_select.json").read_text()
    )


def require(
    test, message="This action is unavailable for the current record.", code=409
):
    if not test:
        raise HTTPException(code, message)


def initialize():
    global pool
    if preview:
        if not file.exists():
            raise RuntimeError("Run catalog.py --preview first")
    else:
        pool = oracledb.create_pool(
            user=os.environ["ORACLE_USER"],
            password=os.environ["ORACLE_PASSWORD"],
            dsn=os.environ["ORACLE_DSN"],
            min=1,
            max=8,
            increment=1,
        )
        with pool.acquire() as c:
            c.cursor().execute("alter session set current_schema = " + owner())


def owner():
    name = os.environ["ORACLE_SCHEMA"].upper()
    if not re.fullmatch("[A-Z][A-Z0-9_$#]*", name):
        raise ValueError("Invalid schema")
    return name


@contextmanager
def connect(write=False):
    c = sqlite3.connect(file, timeout=10) if preview else pool.acquire()
    try:
        if preview:
            c.execute("pragma foreign_keys=on")
            if write:
                c.execute("begin immediate")
        else:
            c.cursor().execute("alter session set current_schema = " + owner())
            c.call_timeout = 20000
        yield DB(c)
        if write:
            c.commit()
    except (sqlite3.IntegrityError, oracledb.IntegrityError) as e:
        raise HTTPException(
            409, "Check unique values, related records and allowed quantities."
        ) from e
    except oracledb.DatabaseError as e:
        raise HTTPException(
            503, "Oracle operation interrupted. Refresh and reconcile before retrying."
        ) from e
    finally:
        c.rollback()
        c.close()


def adapt(q):
    return (
        re.sub(r"CAST\(([\w.]+) AS DATE\)", r"julianday(\1)", q)
        .replace("MINUS", "EXCEPT")
        .replace("NVL(", "ifnull(")
    )


def cast(v, f):
    if v is None or v == "":
        return None
    try:
        if f["type"] == "number":
            n = Decimal(str(v))
            precision, _, scale = f["sql"].split("(")[1][:-1].partition(",")
            places = int(scale or 0)
            require(
                n.is_finite()
                and n == round(n, places)
                and abs(n) < 10 ** (int(precision) - places),
                "Check numeric precision.",
                422,
            )
            return float(n) if preview else n
        if f["type"] in ("date", "datetime-local"):
            x = dt.datetime.fromisoformat(str(v))
            require(x.tzinfo is None, "Use local warehouse time.", 422)
            return x.isoformat(" ") if preview else x
    except (ValueError, InvalidOperation, OverflowError, IndexError):
        raise HTTPException(422, "Invalid number or date.")
    require(
        isinstance(v, str) and v.strip() and ("options" not in f or v in f["options"]),
        "Invalid field value.",
        422,
    )
    return v.strip()


def condition(where):
    return " and ".join(
        k + "=:w" + str(i) if v != None else k + " is null"
        for i, (k, v) in enumerate(where.items())
    ), {"w" + str(i): v for i, v in enumerate(where.values()) if v != None}


class DB:
    def __init__(self, c):
        self.c = c

    def run(self, q, b=None):
        cur = self.c.cursor()
        if preview and b:
            b = {
                k: v.isoformat(" ") if isinstance(v, dt.datetime) else v
                for k, v in b.items()
            }
        cur.execute(adapt(q) if preview else q, b or {})
        return cur

    def rows(self, q, b=None):
        def decode(x):
            if hasattr(x, "read"):
                return x.read()
            if not preview and isinstance(x, float):
                return Decimal(str(x))
            return x

        cur = self.run(q, b)
        names = [d[0].lower() for d in cur.description]
        return [dict(zip(names, [decode(x) for x in row])) for row in cur]

    def find(self, t, lock=False, **where):
        w, b = condition(where)
        return self.rows(
            "select * from "
            + t
            + (" where " + w if w else "")
            + (" for update" if lock and not preview else ""),
            b,
        )

    def one(self, t, lock=False, **where):
        rows = self.find(t, lock, **where)
        require(len(rows) == 1, "Record missing or ambiguous.", 404)
        return rows[0]

    def insert(self, t, values):
        keys = list(values)
        b = {"v" + str(i): v for i, v in enumerate(values.values())}
        q = f"insert into {t} ({','.join(keys)}) values ({','.join(':' + k for k in b)})"
        pk = schema[t]["pk"]
        if len(pk) == 1 and pk[0] not in values:
            if preview:
                return self.run(q, b).lastrowid
            cur = self.c.cursor()
            out = cur.var(int)
            cur.execute(
                q + " returning " + pk[0] + " into :out_id", {**b, "out_id": out}
            )
            return out.getvalue()[0]
        self.run(q, b)
        return values[pk[0]]

    def update(self, t, values, **where):
        w, b = condition(where)
        sets = ",".join(k + "=:v" + str(i) for i, k in enumerate(values))
        require(w and sets)
        require(
            self.run(
                "update " + t + " set " + sets + " where " + w,
                {**b, **{"v" + str(i): v for i, v in enumerate(values.values())}},
            ).rowcount
            == 1
        )

    def call(self, name, *args):
        self.c.cursor().callproc(name, list(args))

    def audit(self, user, t, key, action="UPDATE", old=None, new=None):
        def safe(d):
            return (
                json.dumps(
                    {k: v for k, v in d.items() if k != "password_hash"}, default=str
                )
                if d
                else None
            )

        self.insert(
            "audit_logs",
            dict(
                user_id=user,
                entity_name=t,
                record_identifier=str(key)[:60],
                action_type=action,
                old_values=safe(old),
                new_values=safe(new),
            ),
        )
