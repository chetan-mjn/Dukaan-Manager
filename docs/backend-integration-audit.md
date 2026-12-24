# Backend, Database, and API Integration Audit

**Audit date:** 2026-12-18  
**Scope:** The original read-only audit plus the approved isolated PostgreSQL
integration and workflow follow-up. PostgreSQL write tests and migrations were
restricted to `dukaan_manager_test`; the configured `dukaan_manager` database
was not connected to, migrated, or written during this follow-up.

## Decision checkpoint

**Status: Not cleared for UI redesign.**

The approved disposable PostgreSQL integration suite now passes, and the
dedicated inventory UI plus transaction-header editing are implemented. The
live configured `dukaan_manager` database remains untouched. Final completion
is blocked on the cancellation/void policy decision requested before that
feature is implemented, and the actual Flutter app has not yet been run
against the test-backed FastAPI server. No UI redesign or Google Stitch/Lovable
prompts are included.

## Overall readiness

| Area | Finding |
|---|---|
| Backend implementation | **Verified against PostgreSQL test DB** for authentication, category/product CRUD, transaction headers and lines, totals, stock filters/calculations, constraints, and rollback. |
| Database integration | **Verified on `dukaan_manager_test`** at Alembic head `7a1b2c3d4e5f`; `alembic check` found no schema drift. The configured `dukaan_manager` database was not touched. |
| API integration | **PostgreSQL API workflows verified** through FastAPI TestClient with isolated test accounts. |
| Flutter integration | **Widget-level verification only so far.** Inventory and transaction-header flows have mock-adapter tests; running the Flutter app against the test-backed server remains pending. Earlier phone session successfully completed authenticated reads. |
| Redesign readiness | **Blocked** on cancellation policy approval and live Flutter verification. |

## Backend and database findings

### Models and relationships

SQLAlchemy models exist for `Shop`, `User`, `Category`, `Product`,
`PurchaseParent`/`PurchaseChild`, and `SaleParent`/`SaleChild`. Products are
reused; there is no duplicate product catalogue.

The live database contains `shops`, `users`, `categories`, `products`,
`purchase_parents`, `purchase_children`, `sale_parents`, `sale_children`, and
`alembic_version`. PostgreSQL confirms:

- Shop foreign keys on users, categories, products, and transaction parents.
- Composite shop-scoped child-to-parent and child-to-product foreign keys for
  purchases and sales. Parent deletion cascades to its own children; product
  deletion is restricted.
- Migration `3af8b9c1d204` adds a composite
  `(category_id, shop_id)` → `(categories.id, categories.shop_id)` constraint
  for products. It was applied and verified on `dukaan_manager_test` only; it
  has not been applied to the protected live database.

### Migrations and live database

Migration history is:

1. `6e0c5a433208` — shops and users.
2. `5883befa5cee` — categories and products.
3. `d9f72c1b6a4e` — purchase and sale tables.
4. `3af8b9c1d204` — shop-scoped product category constraint.
5. `7a1b2c3d4e5f` — irreversible purchase/sale cancellation fields.

The configured target is the local PostgreSQL database `dukaan_manager` on
port 5432. At the original audit, the live revision was `d9f72c1b6a4e`. The
disposable test database is at `7a1b2c3d4e5f`, and `alembic check` against that
database reported no pending model/schema operations. No migration was applied
to the live database during the approved follow-up.

At the original audit time, read-only counts showed one shop and one user,
with zero categories, products, purchases, purchase lines, sales, or sale
lines. Earlier startup access logs recorded a registration response of 201 and
subsequent successful login/session reads. The later integration suite created
test accounts and rows only in `dukaan_manager_test`; it did not inspect or
alter the live account or its records.

Live `/db-check` returned `{"database":"connected","test_query_result":1}`.
No live write test was performed.

### Authentication, authorization, and isolation

- Registration normalizes email, hashes passwords, and creates the owner and
  shop in a transaction. Duplicate email is mapped to 409.
- Login returns a signed, expiring JWT. Unknown-user and incorrect-password
  failures both return 401.
- Protected routes use the bearer token to resolve the current user; shop
  ownership is derived from that user rather than request-supplied `shop_id`.
- The Flutter client stores the token with `flutter_secure_storage`, adds it to
  requests, and clears it on 401 responses.
- Services scope category, product, purchase, sale, and stock queries by the
  authenticated user's `shop_id`. Tests cover cross-shop access and transaction
  constraints.

### Calculations, transactions, and error handling

- Purchase and sale amounts are calculated server-side as quantity × rate.
- Parent totals are recalculated after line creation, update, and deletion;
  line mutations lock the parent and commit/rollback transactionally.
- Stock is computed from summed purchase quantities minus summed sale
  quantities, grouped by `ProductID`, scoped to shop, and includes zero-movement
  products. It is not persisted as an inventory balance. Negative balances are
  possible; there is no stock-sufficiency rule.
- Pydantic schemas validate numeric ranges, decimal precision, required patch
  fields, and text lengths. SQLAlchemy failures are logged and returned as a
  generic 500 response.
- Transaction-header patch endpoints update supplier/customer and transaction
  dates; the Flutter transaction screen now exposes those fields. Whole-
  transaction cancellation is not yet implemented. The proposed additive,
  history-preserving design is awaiting the user's policy decision below.

## API and Flutter integration

The live OpenAPI document includes health, authentication, shop, category,
product, purchase, sale, and stock routes. Unauthenticated live GET requests
to `/api/v1/auth/me`, `/api/v1/shops/me`, categories, products, purchases,
sales, and stock returned 401 as expected.

The running phone app's backend access log showed successful requests for
registration (201), login (200), `/api/v1/auth/me` (200),
`/api/v1/shops/me` (200), categories (200), products (200), sales (200), and
stock (200). The app's startup health request also returned 200. No live
category/product/purchase/sale write was initiated during this audit.

Flutter repositories and models align with the observed API shapes for
category/product pages, transaction children/totals, and stock items. Error
mapping, loading states, retry controls, and empty states are present. The
sales/purchases screen can create a parent with lines and add/edit/delete
lines and edit transaction headers; sale product selection retrieves stock.
The `/inventory` and `/stock` routes now display a dedicated, filterable
inventory screen with stock quantities and product/category details. Limits:

- The Flutter application has not yet been run against the FastAPI server
  connected to `dukaan_manager_test`; Flutter widget tests use a mock HTTP
  adapter.
- Safe whole-transaction cancellation is awaiting the policy choice below.
- Categories/products UI operations are implemented, but widget tests mostly
  verify display; CRUD behavior is primarily covered at the backend/API layer.

## Functional test results

Executed during the approved follow-up:

- `python -m pytest -q`: **26 passed, 5 skipped**. The regular TestClient
  fixtures use isolated in-memory SQLite; PostgreSQL-only tests are skipped
  unless the dedicated test-database URL is provided.
- `tests/integration/test_postgres_workflows.py`: **6 passed** against the
  local `dukaan_manager_test` database, including authentication, category and
  product CRUD, tenant isolation, transaction mutations/totals, stock filters,
  database constraints, and rollback behavior.
- `flutter analyze`: **No issues found.**
- `flutter test`: **15 passed.** The inventory, transaction-header, and
  transaction-void widget tests use a mocked HTTP adapter; this does not verify
  a live Flutter-to-API round trip.
- `alembic check` against `dukaan_manager_test`: **No new upgrade operations
  detected** at revision `7a1b2c3d4e5f`.
- `git diff --check`: **Passed.**
- Live read-only API/database checks: health 200, database query 1, OpenAPI
  200, protected routes 401 without credentials; authenticated phone reads
  returned 200 in the earlier startup access log. No live database operation
  was performed during this follow-up.

### Workflow verification matrix

| Workflow | Status | Evidence / limitation |
|---|---|---|
| Register/login and retrieve user's shop | **Verified on PostgreSQL test DB** | Test accounts register/login and retrieve authenticated user/shop; unauthenticated access is rejected. |
| Category create/read/update/delete | **Verified on PostgreSQL test DB** | CRUD, category tenant isolation, and database-level product/category tenant constraint pass. |
| Product create/read/update/deactivate | **Verified on PostgreSQL test DB** | CRUD and category/product tenant constraints pass. |
| Purchase create, line totals, update/delete lines, header edit, void | **Verified on PostgreSQL test DB** | Multiple lines, totals, line edits/deletes, header edits, irreversible optional-reason void, post-void mutation rejection, isolation, and rollback are covered. |
| Sale create, line totals, update/delete lines, header edit, void | **Verified on PostgreSQL test DB** | Multiple lines, totals, line edits/deletes, header edits, irreversible optional-reason void, post-void mutation rejection, and shop scoping are covered. |
| Stock after purchases/sales | **Verified on PostgreSQL test DB** | ProductID grouping, duplicate names, zero-movement products, details, search/category/active filters, and shop scoping are tested. |
| Flutter inventory and header editing | **Verified with widget tests only** | Inventory details/search and transaction-header PATCH request are covered by mocked-API tests. |
| Flutter live integration | **Not yet verified** | App still needs to run against FastAPI configured for `dukaan_manager_test` and exercise the approved workflows. |

## Cancellation implementation

The current purchase and sale parent tables have only `id`, `shop_id`, supplier
or customer, transaction date, and total; they contain no cancellation/status
fields. The proposed implementation is an additive migration that records a
nullable cancellation timestamp, cancelling user, and reason on each parent.
It would retain all lines and original totals, make cancellation explicit in
the API/UI, reject later header/line mutations, and exclude cancelled parent
lines from stock calculations. This avoids permanent deletion and keeps an
audit trail.

Policy implemented: **irreversible void** (no reactivation endpoint) with an
**optional reason**. The migration and API/UI behavior preserve history,
return 409 for repeated void or post-void mutations, and exclude cancelled
parents from stock aggregation.

## Remaining blockers

1. Run the actual Flutter app against FastAPI configured exclusively for
   `dukaan_manager_test`, using test accounts, then verify category/product,
   purchase/sale, line mutation, inventory, and cancellation workflows.
2. Keep the protected `dukaan_manager` database untouched. Its migration
   revision predates `7a1b2c3d4e5f`; applying any pending migrations there
   requires a separately confirmed target and explicit approval.

UI redesign and Stitch/Lovable prompts remain out of scope until the approved
integration work is complete and verified.
