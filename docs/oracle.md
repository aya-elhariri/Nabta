# Nabta on Oracle 21c XE

The local app uses the existing wms-xe Docker container inside WMS-Oracle-XE, reached through 127.0.0.1 port 1521 and service XEPDB1. NABTA_OWNER holds the installed objects. NABTA_API is the application login. A separate NABTA_QA_OWNER and NABTA_QA_API pair is reserved for integration tests. WMS_OWNER and WMS_APP remain independent. No installation or test command runs on application startup.

Keep *.local files private and outside version control. The two *-owner.local files hold provisioning credentials. The server reads only nabta.local. The service uses one FastAPI worker with in-memory session state on loopback. Oracle stores business records, accounts, grants and audit events. Redis is used for the separate HTTPS deployment configuration.

See [database walkthrough](database.md) for a fresh checkout.

## Installation record

The installer read the table, constraint and index scripts, loaded the 109 original sample inserts in order, deployed the original PL/SQL and reporting definitions, and executed the nine R4 queries. SQL*Plus encountered inline comments after statement terminators in the sample file. The installer sends the original insert statements individually through the Oracle driver. Explicit seed IDs require advancing identity sequences before generated IDs can be used. No table definition was edited.

On this engine, creating VW_SHIPMENT_DELAY_ANALYSIS raises ORA-01799. The app executes the unchanged SELECT from that view using backend/delay_select.json. Its synonym is omitted. The 10 other views and 13 other synonyms were installed. Report access still covers all 20 queries. The separate user-control bonus script targets SYSTEM and includes unrelated account management. It was not run. The supplied test script commits stock changes, so verification uses the isolated QA schema instead.

Existing local accounts, password hashes, employee links, role assignments and audit history were imported once. The obsolete sample role for Omar was expired. The SQLite file is retained exclusively for offline rollback. There is no synchronization after cutover.

## Verification and recovery

Run ./verify.ps1 for the distribution manifest. Use ./verify.ps1 -Originals only in the original workspace. Run .venv/Scripts/python check_oracle.py only to exercise the QA schema. It resets QA passwords, creates test documents and commits inventory movements in QA. Never redirect these tests to the live schema. Run npm test --prefix web for browser smoke tests against the local Oracle application. They sign in and generate login audit events.

For rollback, stop the Oracle application with ./oracle.ps1 -Stop and launch ./preview.ps1 for the previous SQLite snapshot. The Git tag nabta-roles-2 records pre-cutover application code. Oracle writes remain separate. Do not remove the shared container or its storage. A production rollout requires separate backup, recovery, TLS and capacity planning.

## Separate container deployment

1. Supply an existing, already installed Oracle service, its service-name DSN, schema owner and a separate application account. The application never installs, migrates or repairs the schema. Check all 56 tables, 10 views plus the direct shipment delay query, 3 functions, 4 procedures and 4 triggers for existence and validity. The active schema is selected per session.
2. Restrict access to required objects. The API reads application tables and views, executes the supplied routines, inserts business and audit data, updates operational records and deletes only role associations. Reserve schema management for the DBA. Check identity allocation after explicit sample IDs. Avoid connecting with a privileged schema owner account.
3. Provision an active SYSTEM_USERS record through an authorized business-data process. Use a unique email, a valid employee link and an Argon2id encoded credential. The supplied sample password strings are not accepted as working credentials. No live password or administrator is created on startup. A trusted operator can generate a hash locally using the following command in app and a secure terminal.

~~~powershell
.venv/Scripts/python -c "import getpass,argon2; print(argon2.PasswordHasher().hash(getpass.getpass()))"
~~~

4. Bootstrap a trusted administrator through a controlled account assignment to SYSTEM_ADMIN with no warehouse. NABTA_ADMIN remains an alias with the same restricted administrative access. The app uses a fixed allowlist in backend/policy.py. Exactly one active assignment is required. INVENTORY_CLERK and PROCUREMENT_OFFICER map to warehouse staff and operations manager respectively. Operational assignments with no warehouse span all sites. The executive role has network read access and reporting. Client accounts use CLIENT_COMPANY_<customer_id> in the existing ROLES table to bind exactly one company. Only active companies are accepted. Assignments are managed through /team. No additional Oracle tables or script changes are required. Review the role matrix in README.md and grant access to the relevant business rows and role assignment operations before deployment.
5. Copy .env.example to .env in app and populate it privately. Configure APP_ORIGIN with the exact HTTPS origin, without a trailing slash. ORACLE_DSN must resolve from the container. Bind a TLS reverse proxy to the local web port. Forward the browser origin and restrict request sizes, login rates and exported data. Do not publish the Redis or API ports.
6. Run docker compose config -q and docker compose up --build -d from app. The Compose stack includes the frontend, backend and private Redis. Oracle is external. Confirm /api/v1/health reports preview false. Test sign-in, session expiry, authorization and password resets. Redis sessions expire in 8 hours or 14 days with Remember me. Restarting the disposable Redis service signs users out.
7. Compare reports with source outputs. Validate warehouse separation, decimal quantities, date and timestamp handling, role mappings, identity generation and grant revocation. Exercise all four procedures, competing users, trigger behavior and failure recovery. Inspect the Oracle movement ledger, order history, stock balances, proof and audit records. Back up the test instance before write tests.
8. Stop with docker compose down. Restore the previous application build using the reviewed Git tag. Handle database recovery independently. A committed procedure cannot be reversed by stopping the service.

## Transaction rules

The four procedures commit or roll back internally. The API prepares its related updates and audit entry on the same connection before the procedure call. It never automatically retries a business command after an ambiguous failure. Check the document, related lines and ledger first. Receiving uses one line per request. Reuse the same receipt and line identifier when reconciling a failed request. A different line number represents another receipt operation.

The app uses ordinary bound DML for workflows without a supplied procedure. The Oracle adapter locks relevant records. The preview serializes writers through SQLite. Preview concurrency results are not evidence of Oracle lock behavior.

## Release limits

The preview translates supported sample literals, virtual columns, constraints and views into local equivalents. It generates preview credentials for the sample users and a local administrator with no employee link. Its low-stock and workflow behavior is implemented in application code. The original schema, sample scripts and logo stay unchanged.

Reservations use one balance per full order line. Each order has one app-created shipment. Split fulfillment, post-dispatch returns, uploaded proof storage, GPS feeds, email and SMS sending are outside this build. Proof fields store references. Shipment locations, attempts, exceptions and notification history can be reviewed in their corresponding screens. Reports use organization-wide views with search and available date filters. They require global access. Per-warehouse report aggregation and large asynchronous exports remain future work.

The separate Compose deployment, load testing, external TLS, recovery drills and production security review remain unverified.
