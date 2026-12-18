# Engineering handover

The Next.js App Router page uses a client-side workspace and hash navigation. Figma node 6:37 supplies the desktop reference and 4:2 supplies mobile. The exported warehouse images, wordmark and form icons live in web/public. Roboto ships locally. The original logo remains at the project root. Custom React controls, native dialogs and CSS share Tailwind styles. TanStack Query caches data and invalidates it after saves. Forms use metadata from the authenticated API. The UI uses native table markup with server-side pagination.

The backend is a single FastAPI service. backend/main.py exposes versioned HTTP routes and exports. backend/policy.py defines the eight roles. backend/team.py handles account assignments and company-scoped tracking. backend/access.py implements authentication, session management, warehouse predicates and grants. backend/workflows.py owns field policies, document transitions, stock movement and audit calls. backend/db.py handles Oracle pooling, queries, value conversion and preview connections. backend/catalog.json records field types, constraints, references, defaults and report mappings. catalog.py generates the application catalog from the source texts and can create a new demo database. It never connects to Oracle.

The route index and input schemas are in openapi.json. Record payloads use values plus a key object for updates and transitions. GET /api/v1/auth/me supplies the permitted tables, editable fields, status actions, warehouse list and reports. Resolve exact record fields from the catalog. Read endpoints accept q, wh, page, size, sort, desc, field, value, since, until and fmt where applicable. Sensitive hash fields are omitted. Network report queries are wrapped for pagination. Business operations are POST requests and should never be automatically retried.

## Workflow map

| Document | Actions | Result |
|---|---|---|
| Purchase requisition | Submit, approve, reject | Approval status |
| Purchase order | Open | Ready to receive |
| Goods receipt | Receive line, close receipt | Balance and ledger entry per line |
| Transfer | Execute | Paired movements and completed transfer |
| Adjustment | Post | Stock change with adjustment source |
| Cycle count | Reconcile | Adjustment for nonzero discrepancies |
| Sales order line | Reserve | Full reservation and pick task |
| Pick task | Complete | Picked line and reservation |
| Sales order | Cancel before shipment | Release reservations and stop picks |
| Shipment | Dispatch, confirm delivery | Deduct picked stock, post shipment items, capture proof |
| Alert or exception | Resolve | Resolution status and timestamp |

## Review scope

The automated preview tests cover schema exposure, permissions, session revocation, inventory workflows, rollback, procedure equivalents, report execution and exports. Browser tests cover administration at two viewport sizes, role-specific home pages, task forms, and client portals. They do not exercise every possible form or confirm visual pixel identity. CI verifies the distributed Oracle files, generates a fresh fixture from the supplied SQL, runs the backend tests and builds Next.js. The full integration suite needs the local preview fixture and the browser suite needs the running services.

Keep secrets, personal data, generated databases and logs out of Git. Never run the original scripts from application startup. No Git remote or external deployment is configured.
