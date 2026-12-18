"""Verify the public database deliverables without a live server."""

from pathlib import Path
import hashlib
import json
import re
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SQL = ROOT / "04_SQL"
SOURCE = SQL / "Warehouse_Project"


def test_original_files():
    manifest = {}
    for line in (ROOT / "docs/original.sha256").read_text().splitlines():
        digest, name = line.split("  ", 1)
        manifest[name.replace(chr(92), "/")] = digest.lower()
    files = [p for p in SOURCE.rglob("*") if p.is_file()]
    assert len([p for p in files if p.suffix == ".sql"]) == 11
    for path in files + list(SQL.glob("*.pdf")) + list(SQL.glob("*.zip")):
        assert (
            hashlib.sha256(path.read_bytes()).hexdigest()
            == manifest[path.relative_to(ROOT).as_posix()]
        )
    with zipfile.ZipFile(SQL / "Warehouse_Project.zip") as archive:
        for info in archive.infolist():
            if not info.is_dir():
                assert info.filename.startswith("Warehouse_Project/")
                assert archive.read(info) == (SQL / info.filename).read_bytes()


def test_bonus_uses_prompts():
    template = (SQL / "user control(BONUS).sql").read_text()
    prompts = re.findall(r"(?im)^ACCEPT (\w+) .* HIDE$", template)
    assert len(prompts) == 3
    assert re.findall(r"(?i)IDENTIFIED BY ([^;]+);", template) == [
        f'"&{name}"' for name in prompts
    ]


def test_delay_query_source():
    reports = (SOURCE / "03_queries/reports.sql").read_text(encoding="utf-8-sig")
    query = re.search(r"VIEW VW_SHIPMENT_DELAY_ANALYSIS AS\s*([^;]+);", reports)[1]
    assert json.loads((ROOT / "backend/delay_select.json").read_text()) == query
