# Warehouse & Logistics Management System — Oracle 21c XE Implementation

Complete relational database implementation (**56 normalized 3NF tables across 9 functional modules**) built for **Oracle Database 21c Express Edition (XE)**.

## Project Directory Structure

```text
Warehouse_Project/
├── 01_schema/
│   ├── 01_tables.sql          # DDL creation of all 56 tables in dependency order
│   ├── 02_constraints.sql     # Primary Keys, Foreign Keys, Unique Keys, and Check Constraints
│   └── 03_indexes.sql         # Oracle function-based unique index & performance indexes
├── 02_data/
│   └── 01_sample_data.sql     # Referentially consistent sample dataset across all 9 modules
├── 03_queries/
│   └── reports.sql            # 9 analytical views & reporting queries (FR-47 to FR-56)
├── 04_programming/
│   ├── functions.sql          # PL/SQL functions (stock availability, UOM conversion, utilization)
│   ├── procedures.sql         # Transactional stored procedures (receiving, reservation, transfer, POD)
│   └── triggers.sql           # Automated triggers (low-stock alerts, transfer validation, audit immutability)
├── 05_testing/
│   └── test_cases.sql         # Positive & negative test suite validating constraints and PL/SQL logic
└── README.md                  # Execution guide and architectural notes
```

## Execution Order (Oracle SQL*Plus / SQL Developer)

Run the scripts sequentially in the following order:

1. `@01_schema/01_tables.sql`
2. `@01_schema/02_constraints.sql`
3. `@01_schema/03_indexes.sql`
4. `@02_data/01_sample_data.sql`
5. `@03_queries/reports.sql`
6. `@04_programming/functions.sql`
7. `@04_programming/procedures.sql`
8. `@04_programming/triggers.sql`
9. `@05_testing/test_cases.sql`

## Key Architectural Highlights

* **Strict 3NF Compliance:** Derived columns (`quantity_available`, `discrepancy_quantity`) use Oracle `VIRTUAL` columns, and transitive dependencies in `GOODS_RECEIPT_LINES` and `SHIPMENT_ITEMS` are resolved via composite foreign keys.
* **Oracle Nullable-Lot Uniqueness:** Enforced via a function-based unique index `ON INVENTORY_BALANCES (product_id, location_id, NVL(lot_id, -1))`.
* **Enforceable Transaction Lineage:** `INVENTORY_TRANSACTIONS` uses explicit foreign keys (`goods_receipt_id`, `adjustment_id`, `transfer_id`, `shipment_id`) governed by a single-source `CHECK` constraint.
