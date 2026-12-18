# Database walkthrough

Start at [04_SQL/Warehouse_Project](../04_SQL/Warehouse_Project/). Its original README describes the class deliverable. Use the steps below for the application. No separate SQL download is required.

## First installation on Windows

Use PowerShell 7, Node.js 24, npm, uv and an Oracle 21c XE Linux container with SQL*Plus available to the oracle OS user. Start a **fresh** development instance with a persistent data volume, XEPDB1 open for writes and port 1521 bound to 127.0.0.1. If Oracle is already provisioned for Nabta, skip installation. The installer creates dedicated application and QA accounts and does not replace existing schemas.

For Docker Desktop, set the container name in the terminal used for setup and every subsequent launch. For the existing WMS-Oracle-XE WSL distribution and wms-xe container, omit this setting.

~~~powershell
$env:NABTA_XE_CONTAINER = 'wms-xe'
docker start $env:NABTA_XE_CONTAINER
~~~

Run these commands at the repository root after Oracle is ready. The installer needs local administrative access through the container. The application uses its own restricted database account.

~~~powershell
./verify.ps1
uv venv --python 3.12
uv pip install -r backend/requirements.txt
npm ci --prefix web
.venv/Scripts/python.exe oracle_setup.py
./oracle.ps1
~~~

Open [Nabta](http://127.0.0.1:3000) and [database health](http://127.0.0.1:3000/api/v1/health). Check that the database is Oracle, the service is XEPDB1 and preview is false. The installer generates an initial account fixture if preview.db does not exist. The initial administrator uses preview@nabta.local and the password in admin.local. Other generated sign-ins are in accounts.local. Protect local files. The Oracle server reads its connection settings from nabta.local and never uses SQLite as fallback storage.

The installer uses the three schema files followed by the original sample inserts, views, PL/SQL and R4 queries. It imports account assignments, advances identity sequences past explicit seed IDs, and grants object access. A failed installation may have committed Oracle DDL. Check what was created before attempting recovery. Do not run this installer against a shared production schema.

## Where the application uses Oracle

| Operation | Oracle object | Application code |
|---|---|---|
| Receive one line | sp_receive_goods_line | [Receiving](../backend/workflows.py) |
| Reserve an order line | sp_reserve_order_stock | [Fulfillment](../backend/workflows.py) |
| Execute a transfer | sp_execute_stock_transfer | [Stock movement](../backend/workflows.py) |
| Confirm delivery | sp_confirm_shipment_delivery | [Delivery](../backend/workflows.py) |
| Stock, unit conversion and capacity | fn_get_available_stock, fn_convert_uom_quantity, fn_get_warehouse_utilization | [API routes](../backend/main.py) |
| Alert on low stock, validate transfer locations and protect both ledgers | [Four triggers](../04_SQL/Warehouse_Project/04_programming/triggers.sql) | Oracle fires these during writes |
| Reporting | [Report definitions](../04_SQL/Warehouse_Project/03_queries/reports.sql) and [R4](../04_SQL/Warehouse_Project/R4_DQL_Queries.sql) | [Catalog](../backend/catalog.json) and [Oracle adapter](../backend/db.py) |

Oracle XE rejected the shipment delay view with ORA-01799. The adapter runs the original SELECT directly. See [installation notes](oracle.md) for the details. The installer skips the optional user control example targeting SYSTEM and the SQL tests that commit changes. The user control distribution template prompts for passwords through SQL*Plus and is separate from the application roles.

## Independent checks

Connect to XEPDB1 with an authorized account and run the following read-only queries. Compare a new order number with the Sales orders screen. A restricted account sees only objects it can access.

~~~sql
SELECT SYS_CONTEXT('USERENV', 'CON_NAME') AS container_name FROM dual;

SELECT COUNT(*) AS warehouse_tables
FROM all_tables WHERE owner = 'NABTA_OWNER';

SELECT object_type, status, COUNT(*) AS objects
FROM all_objects
WHERE owner = 'NABTA_OWNER'
GROUP BY object_type, status
ORDER BY object_type, status;

SELECT order_number, order_status, total_amount
FROM NABTA_OWNER.sales_orders
ORDER BY sales_order_id DESC FETCH FIRST 10 ROWS ONLY;
~~~

Use check_oracle.py for write tests in the dedicated QA schema only. It resets QA passwords and commits test transactions. Stop the application with ./oracle.ps1 -Stop. This leaves the Oracle container and its data intact.
