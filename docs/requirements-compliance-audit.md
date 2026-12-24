# Dukaan Manager Requirements Compliance Audit

**Source:** `DukaanManager 7Dec2026 (3).pdf`  
**Updated:** 20 December 2026  
**Scope:** Backend implementation of the outstanding first-version requirements.
No frontend redesign was started.

## Executive result

The backend now implements and has PostgreSQL integration evidence for the
main first-version business workflows: authentication, shop profile,
categories/products, purchases/sales, customer and supplier accounts,
payments, stock ledger/adjustments, low-stock filtering, dashboard/reports,
and sale-bill PDF generation. Tenant scoping and transaction/stock integrity
are enforced in the application and database.

**Backend status: substantially implemented and verified on the isolated
`dukaan_manager_test` database.** It is not a complete end-to-end release:
the Flutter screens for the newly added modules have not been implemented or
verified, password recovery is unavailable without a delivery provider, and
paid transactions/payments cannot yet be reversed through a refund workflow.
Those are explicit limitations below, not assumed capabilities.

## Access to databases and migration

- The `.env` database name was replaced in-memory with
  `dukaan_manager_test` for database commands and integration tests. Every
  PostgreSQL operation was guarded by database name, local server address,
  port, and expected Alembic revision.
- The pre-migration checks found 94 products, 31 purchase parents, and 13 sale
  parents, with no negative/zero transaction quantities or negative rates.
- New additive migration `62a362cd739c` was applied **only** to
  `dukaan_manager_test`, from `7a1b2c3d4e5f`. It adds the new account, payment,
  stock movement, and audit tables; extends existing shop, user, product, and
  transaction tables; and backfills product codes, bill numbers, snapshots,
  and stock movements. Existing product/purchase/sale records were retained.
- After integration tests, the stock movement ledger reconciled for every
  product against opening stock + active purchases - active sales + stock
  adjustments.
- `alembic check` reports no schema drift at `62a362cd739c`.
- The migration downgrade intentionally raises an error rather than dropping
  financial/stock history. A reviewed export and a separate data-retention
  plan are required before any downgrade.
- **The production `dukaan_manager` database was not queried, migrated, or
  written.** No production migration is authorized by this report.

## Schema mapping

| Requirement area | PostgreSQL model/table | Main relationships and constraints |
|---|---|---|
| Shop and owner | `Shop` / `shops`; `User` / `users` | User belongs to a shop. Email and mobile are individually unique; registration accepts either identifier. Shop profile includes phone, address, category, and GSTIN. |
| Categories | `Category` / `categories` | Shop-scoped; product/category composite FK prevents cross-shop assignment. |
| Products | Existing `Product` / `products` reused | Shop-scoped product code and barcode uniqueness; category composite FK; product code, brand, MRP, image URL, opening stock, minimum stock, GST rate and price fields. |
| Purchases | `PurchaseParent` / `purchase_parents`; `PurchaseChild` / `purchase_children` | Composite shop-scoped parent/product FKs; optional supplier FK; decimal quantity/rate; snapshots, discount/tax, audit and line cancellation fields. |
| Sales | `SaleParent` / `sale_parents`; `SaleChild` / `sale_children` | Composite shop-scoped parent/product FKs; optional customer FK; unique generated bill number per shop; due date; decimal quantity/rate; snapshots, discount/tax and cancellation fields. |
| Customer/supplier accounts | `Customer` / `customers`; `Supplier` / `suppliers` | Shop-scoped; optional contact details, account type/credit limit, opening balance, active status, and nonnegative balance constraints. |
| Payments | `CustomerPayment`, `CustomerPaymentAllocation`, `SupplierPayment` | Shop-scoped composite FKs to the account, sale or purchase; positive amount and supported payment-mode checks. Customer payments allocate to a selected sale or oldest-due-first. |
| Stock and audit | `StockMovement` / `stock_movements`; `TransactionAuditEvent` / `transaction_audit_events` | Product/shop composite FK, nonzero movement check, movement-type check, actor references, and retained transaction/line change events. |

Existing product/category functionality is extended rather than duplicated.
The parent-child transaction structure remains intact.

## Requirement comparison

Classification: **1** fully implemented and verified; **2** implemented but not
fully verified; **3** partially implemented; **4** not implemented; **5** not
applicable or needs clarification.

| Original requirement | Existing implementation and evidence | Status / remaining discrepancy |
|---|---|---|
| Register/login; authenticated shop access | Email or mobile registration/login, password hashing, JWT and authenticated shop endpoints. PostgreSQL verifies registration/login/shop retrieval; mobile-only login is covered by the backend unit/API suite. | **1** for registration/login. Password recovery is **4** until an SMS/email delivery provider is configured; no reset token is exposed or falsely reported as delivered. |
| Shop profile and owner/contact details | Authenticated `GET/PATCH /api/v1/shops/me`; persists owner name, phone, address, business category, GSTIN. PostgreSQL profile update and user/shop association are tested. | **1** for API. No new Flutter profile UI in this backend-only phase. |
| Categories | Shop-scoped create/list/get/update/deactivate, tenant checks and database constraints. | **1**; PostgreSQL category CRUD and cross-shop category FK are tested. |
| Product catalogue, editing, search and barcode | Existing product endpoints extended with product code, brand, MRP, minimum/opening stock, GST and image URL; search covers name/code/brand/barcode. Duplicate code/barcode conflicts are surfaced. | **1** for API/model paths exercised by tests. Image is currently an optional URL, not an upload/storage service. |
| Product inventory fields and starting stock | Product opening stock creates a ledger movement; minimum stock drives stock filters and dashboard count. PostgreSQL verifies opening-stock reconciliation. | **1** for API/database. Image upload and Flutter entry UX remain unavailable. |
| Multi-line purchases and computed totals | Parent/child purchase APIs create/update/void lines and edit supplier/date headers. Backend computes discount, tax and totals; payment and stock entries are transactional. PostgreSQL tests multiple lines, edits, deletes/voids, totals and rollback. | **1** for tested backend behavior. |
| Multi-line sales, customer, bill number and totals | Sale parent/child APIs; unique generated bill number; optional customer and due date; backend line, discount, tax and parent calculations. PostgreSQL tests multi-line totals and editing. | **1** for tested backend behavior. |
| Discounts and GST | Per-line percentage discount; product GST copied to the line; GST is calculated tax-exclusive after discount and money rounds half-up to cents. PostgreSQL test verifies a discounted 18% GST sale. | **1** for implemented rule. Rates, currency, and tax treatment are not shop-configurable; the selected policy is fixed. |
| Stock balance and no negative stock | Stock ledger reconciles opening + purchases - sales + adjustments; sales and purchase reversals lock products and reject negative balances. Product-ID aggregation avoids name collisions; calculations are shop-scoped and cancellation-aware. | **1** for tested backend behavior. Existing ledger reconciliation returned no mismatched product IDs. |
| Low-stock view and inventory adjustments/history | `GET /api/v1/stock` supports search/category/active/low-stock filters; adjustment and movement-history endpoints; authenticated tenant filtering. PostgreSQL tests opening stock, adjustment, failed negative adjustment and low-stock count. | **1** for API. No Flutter Inventory screen has been added in this phase. |
| Customer records, credit and balances | Customer create/list/get/update/deactivate, search, ledger, opening balance, credit limit and warning flag; credit limit warns but does not block. Due-date overdue balance is explicit; no automatic terms are applied. | **1** for core API flows tested on PostgreSQL; credit-limit warning is covered by the SQLite API suite. |
| Customer payments | Payment endpoints record amount/date/mode/reference/remarks. Payments can target a sale or allocate oldest-due-first; backend prevents overpayment and updates outstanding balances. | **1** for create/allocation/balance tested. Payment correction, refund, and deletion APIs are not implemented. |
| Supplier records, payable balances and payments | Supplier create/list/get/update/deactivate, ledger and payment endpoints. Opening balances are positive amounts owed by the shop; payments can be attached to a purchase. | **1** for tested create/payment/balance and shop isolation. Payment correction/reversal APIs are absent. |
| Dashboard | Shop-scoped sales/purchases today, customer/supplier outstanding, active product count, low-stock count, and collections today. | **1** for endpoint implementation; responses are exercised by SQLite and PostgreSQL API tests. No Flutter dashboard metrics integration was tested. |
| Reports | Date-range sales report (daily totals, product totals, payment-mode collections), purchases report and outstanding report. Date-range validation caps reports at 366 days. | **1** for implementation; sales/purchase report paths are API-tested. No exported spreadsheet or report UI is included. |
| Bill generation | Authenticated `GET /api/v1/sales/{sale_id}/bill.pdf` generates a PDF for non-cancelled sales; access is shop-scoped. PDF signature and endpoint are tested on both SQLite API tests and PostgreSQL. | **1** for endpoint generation. Uses built-in Latin-1 fonts; non-Latin-1 text is replaced, and Android sharing/UI is not implemented here. |
| Transaction cancellation and history | Parent cancellation is soft-voided with actor/time/reason; line removal is also soft-voided and audited. Stock totals exclude voided transactions; attempted stock-negative purchase cancellation is rejected. | **1** for unpaid cancellation and retained history in PostgreSQL tests. Paid transaction cancellation is intentionally rejected: no refund/reversal workflow exists. |
| Tenant isolation and authorization | Authenticated routes derive `shop_id` from the JWT user; composite FKs prevent cross-shop product/category/transaction/payment links. PostgreSQL tests verify cross-shop customer/supplier/product visibility and constraints. | **1** for tested backend scope. |
| Validation and transaction consistency | Pydantic validations, database checks/FKs, grouped writes, rollback handling, row locks for stock/account balances, explicit HTTP conflict/not-found errors. PostgreSQL tests verify rollback and constraints. | **1** for tested paths. General retry/idempotency and operational observability are outside this implementation. |
| Flutter workflows and visual redesign | Existing Flutter frontend was not modified. Prior frontend shell still contains placeholders for some modules. | **4** for new customer/supplier/payment/report/adjustment/PDF screens and live UX verification. This phase intentionally stopped before frontend work. |
| Future enhancements (GST returns, gateway, AI prediction, branches, etc.) | Not added. | **5**; these are outside first-version scope. |

## API surface added or extended

- Accounts: `/api/v1/customers` and `/api/v1/suppliers` create/list/get/update,
  `/{id}/ledger`, and `/{id}/payments`.
- Stock: `/api/v1/stock` with low-stock/search filters,
  `/products/{id}/adjustments`, and `/products/{id}/movements`.
- Shop: `PATCH /api/v1/shops/me`.
- Dashboard and reports: `GET /api/v1/dashboard`,
  `/api/v1/reports/sales`, `/purchases`, and `/outstanding`.
- Sales: bill PDF at `GET /api/v1/sales/{id}/bill.pdf`; transaction create,
  edit, line mutation and cancellation routes now pass the authenticated actor
  and map stock/payment/account errors to explicit HTTP responses.
- Products: existing CRUD and barcode lookup retained and extended.

## Verification results

- Python compilation: **passed**.
- Backend SQLite/API suite: **29 passed, 7 PostgreSQL tests skipped** when no
  integration URL is supplied.
- PostgreSQL integration suite against local `dukaan_manager_test`:
  **7 passed**. Covers authentication/shop profile, tenant isolation,
  category/product CRUD, multiple purchase/sale lines, calculations and
  discounts/GST, line/header changes, account/payment/ledger flows, stock
  adjustments, reports/dashboard, PDF generation, cancellation, constraints,
  and rollback.
- Alembic schema check against the same test database: **no drift** at
  `62a362cd739c`.
- Stock ledger reconciliation after migration and integration tests:
  **no mismatches**.
- Flutter analyze/tests and device integration were **not rerun**; no Flutter
  source was changed.
- The only reported test warning is the existing Starlette/httpx test-client
  deprecation notice.

## Remaining work / release blockers

1. Implement Flutter forms, inventory/account/report screens, bill download
   and Android sharing; then run Flutter analyze/tests and live API flows.
2. Decide and implement a financial correction policy for cancelling a
   transaction that has payments and for reversing a payment. Until then,
   those operations return conflict and preserve the original records.
3. Configure an approved SMS/email provider before implementing password
   recovery.
4. Decide if product images require upload/storage rather than an image URL,
   and whether non-Latin scripts and INR currency formatting are required in
   generated PDFs.
5. Apply migration `62a362cd739c` to any non-test environment only after an
   independently reviewed backup/target check and explicit authorization.

The project README records FastAPI as an approved backend choice; the earlier
audit's uncertainty about stack approval is superseded.
