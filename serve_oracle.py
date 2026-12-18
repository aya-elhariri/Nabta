"""Loopback-only Oracle XE service. Never falls back to preview storage."""

import os, json, time
from pathlib import Path
import oracledb, uvicorn

root = Path(__file__).resolve().parent


def configure(qa=False):
    cfg = json.loads((root / ("nabta_qa.local" if qa else "nabta.local")).read_text())
    expected = "NABTA_QA" if qa else "NABTA"
    if (
        cfg["ORACLE_SCHEMA"] != expected + "_OWNER"
        or cfg["ORACLE_USER"] != expected + "_API"
        or cfg["ORACLE_DSN"] != "127.0.0.1:1521/XEPDB1"
    ):
        raise RuntimeError("Unexpected XE configuration")
    os.environ.update(
        cfg, NABTA_MODE="oracle-local", APP_ORIGIN="http://127.0.0.1:3000"
    )
    return cfg


if __name__ == "__main__":
    cfg = configure()
    for i in range(80):
        try:
            with oracledb.connect(
                user=cfg["ORACLE_USER"],
                password=cfg["ORACLE_PASSWORD"],
                dsn=cfg["ORACLE_DSN"],
                tcp_connect_timeout=3,
            ) as c:
                c.cursor().execute("select count(*) from NABTA_OWNER.warehouses")
            break
        except oracledb.DatabaseError as e:
            if i == 79 or e.args[0].code in [1017, 28000, 942]:
                raise
            time.sleep(2)
    uvicorn.run("backend.main:app", host="127.0.0.1", port=8137, access_log=False)
