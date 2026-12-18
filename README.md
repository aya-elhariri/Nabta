# Nabta WMS

Nabta is an Oracle 21c XE warehouse management project with a Next.js interface and a FastAPI service. Start with the [Oracle deliverables](04_SQL/) or the [database walkthrough](docs/database.md).

## Database project

| Deliverable | Files |
|---|---|
| Relational schema | [Tables](04_SQL/Warehouse_Project/01_schema/01_tables.sql), [constraints](04_SQL/Warehouse_Project/01_schema/02_constraints.sql), [indexes](04_SQL/Warehouse_Project/01_schema/03_indexes.sql) |
| Seed data | [109 inserts](04_SQL/Warehouse_Project/02_data/01_sample_data.sql) |
| Oracle PL/SQL | [Functions](04_SQL/Warehouse_Project/04_programming/functions.sql), [procedures](04_SQL/Warehouse_Project/04_programming/procedures.sql), [triggers](04_SQL/Warehouse_Project/04_programming/triggers.sql) |
| Reporting | [Analytical views](04_SQL/Warehouse_Project/03_queries/reports.sql), [R4 queries](04_SQL/Warehouse_Project/R4_DQL_Queries.sql), [relational algebra PDF](04_SQL/Deliverable%20R4%20-%20DQL%20Reports%20and%20Relational%20Algebra.pdf) |
| Testing | [Original SQL tests](04_SQL/Warehouse_Project/05_testing/test_cases.sql), [isolated Oracle workflow tests](check_oracle.py) |
| Bonus | [Views and synonyms](04_SQL/Warehouse_Project/views%20and%20Synonyms%28BONUS%29.sql), [user control template](04_SQL/user%20control%28BONUS%29.sql) |

All 11 SQL files in Warehouse_Project are byte-for-byte originals. The separate user control example prompts for three passwords instead of publishing hardcoded credentials. The ZIP is the original partial archive. Use the expanded directory for installation.

## Fresh checkout

Clone the repository and run commands from its root. All SQL sources required by the installer are included. For Oracle, follow the [fresh installation guide](docs/database.md). For a local demo without Oracle, use the optional preview below. Local configuration files, databases, passwords and prior rollback checkpoints are excluded from Git.

## Start the Oracle application on Windows

Open PowerShell 7 at the repository root. Run ./oracle.ps1 and open [Nabta](http://127.0.0.1:3000). Stop just the Nabta services with ./oracle.ps1 -Stop. Add -Rebuild after frontend changes. The launcher uses the existing WMS-Oracle-XE WSL distribution and its wms-xe Docker container. It checks that the app reaches Oracle before reporting success. It leaves the shared database running when the app stops.

Sign in with the accounts and passwords already configured locally. The existing administrator email still contains the word preview. It identifies an account and does not select a database. Verify [the live connection](http://127.0.0.1:3000/api/v1/health) for database Oracle, service XEPDB1 and preview false. Sessions are process-local on loopback and end on API restart.

See [Oracle setup and test notes](docs/oracle.md). Do not rerun oracle_setup.py on an installed system. The app never falls back to SQLite.

## Optional offline preview only

Use PowerShell 7 inside B:\my\Nabta\app. The first setup needs Node 24, npm, uv and Python 3.12. The existing workspace has dependencies installed.

~~~powershell
./preview.ps1
~~~

Open [Nabta](http://127.0.0.1:3000) using the numeric host shown here. Sign in with **preview@nabta.local** and the locally configured password (admin.local for new previews). This account is now restricted to user administration. The preview runs on loopback. Do not expose it to the network. Preview mode uses a local SQLite file and process-local session storage. Edits persist in preview.db. Stopping the preview clears sessions.

Open [API documentation](http://127.0.0.1:8137/docs) while the preview is running. Use the web application for writes. The API requires the X-Nabta request header with value 1 and checks browser origins.

### Role-based sign-in

Use the same sign-in page for all eight roles. The server chooses the workspace from the active assignment. The system administrator can create a user or select Manage, choose an existing role, assign warehouse or company scope and set or reset a password. Saving replaces previous grants. Existing sessions expire on their next request. You cannot edit your own administrator account.

Newly generated preview passwords are in accounts.local on this computer only. Protect this file like a password list. It is excluded from Git and the Docker build. It records initial credentials, never subsequent password changes. The upgrade preserved passwords already set for Ahmed and Sara. The administrator can set new ones. An account without a role cannot sign in.

| Job | Preview email | Start here |
|---|---|---|
| System admin | preview@nabta.local | Manage users and assign one role |
| Warehouse manager | ahmed.mansour@wms-logistics.eg | Review transfer and adjustment requests, reconcile counts |
| Warehouse staff | sara.elsayed@wms-logistics.eg | Receive, pick and count |
| Operations manager | omar.farouk@wms-logistics.eg | Approve purchasing and open orders |
| Operations staff | mona.kamel@wms-logistics.eg | Request supplies and reserve stock |
| Logistics manager | tarek.hassan@wms-logistics.eg | Prepare, dispatch and confirm shipments |
| Executive manager | executive@nabta.local | View metrics and export reports |
| Client company | procurement@nileretail.eg or supply@deltahospitals.eg | Review own items and delivery timeline |

Use My tasks to start work, add items to a new document or review pending actions. A transfer requires access to both warehouses. Pick and dispatch are separate responsibilities. Executive access is read only. Client accounts cannot query raw business tables. Team membership choices and permission descriptions come from backend/policy.py.

### Stop, restart and undo

~~~powershell
./preview.ps1 -Stop
./verify.ps1
~~~

The preview stop command targets the two process IDs and start times recorded by the launcher. The verifier checks the 15 distributed files. On the original development machine, ./verify.ps1 -Originals checks the separate 22-file baseline. To rebuild after source edits, stop and run ./preview.ps1 -Rebuild.

For Oracle mode, run ./oracle.ps1 -Stop instead. Keep a private copy of the local connection files. The separate Oracle schemas remain in XEPDB1. Moving the application cannot undo committed business transactions.

## First walkthrough

- Use **Find a page** to search the left navigation. Choose a warehouse in the header to scope operational lists. Master data is shared. Network reports and organization-wide administration require broader grants.
- Select a row to see all fields. Links in the detail dialog open related records with the parent filter set. Add record carries that parent ID into a new line. Clear the filter using the chip above the list.
- Review stock in Inventory balances. Search by identifiers, filter by product, or inspect transaction history. The dashboard charts each product in its base unit. Utilization follows the supplied calculation. Confirm local capacity units before using the figure as physical space utilization.
- Create a purchase order and add lines while it is in draft. Open the order. Create a goods receipt for the same warehouse. Choose Receive line and supply the receipt line number and PO line number separately. Check received stock after each confirmation. Close the receipt when finished.
- Create a sales order with a shipping address belonging to the customer. Add all order lines before reserving. Reserve each line from one sufficient balance. Complete the generated pick tasks. Create one shipment for that order. Dispatch when all lines are picked. Confirm delivery with a recipient and optional references. Use the order cancellation action before creating a shipment to release stock.
- Create a stock transfer, adjustment or cycle count. Add its lines and use Execute transfer, Post adjustment or Reconcile count on the header. Reconciliation checks for stale balances and records discrepancies through an adjustment.
- Use User administration to manage access. Choosing Suspended disables sign-in. Employee profiles can be linked or created for operational users.
- Use CSV or Excel to download the filtered dataset up to 10,000 rows. Print applies to the displayed page. List pages show 20 rows. Product shortcuts cover the first 200 products. Searchable relationship selectors fetch 100 matches at a time.

## Verification

~~~powershell
./verify.ps1
.venv/Scripts/python -m pytest -q
.venv/Scripts/ruff check backend --select F
npm test --prefix web
~~~

Backend integration tests copy the preview database to a temporary directory. Run them against a clean preview fixture. Browser tests default to the running Oracle app. Set NABTA_TEST_DB to preview only for SQLite. Tests need a running server and Playwright Chromium. Run npx playwright install chromium inside web or set CHROMIUM_PATH to an installed Chromium executable. The tests sign in and out, which adds audit entries. Screenshots are in web/test-results. Stop the preview before building a new web bundle.

## Implementation notes

- [Oracle deployment and limitations](docs/oracle.md)
- [Engineering handover](docs/engineering.md)
- [Database catalog and report definitions](backend/catalog.json)
- [Original checksums](docs/original.sha256)
