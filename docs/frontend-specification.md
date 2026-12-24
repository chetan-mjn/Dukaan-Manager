# Dukaan Manager Frontend Specification

## 1. Purpose and source of truth

This specification aligns the Android-first Flutter client with the backend
currently present in this repository. It describes the intended UI and the
work needed to integrate it; it does not claim that every screen is already
implemented in Flutter.

The backend is FastAPI + SQLAlchemy + PostgreSQL. Business data is scoped to
the authenticated user's shop. The API, its Pydantic request/response models,
and service behavior are authoritative. Never infer support from a UI
placeholder or from a model field without a registered API operation.

## 2. Existing Flutter project and integration status

The Flutter app is in `frontend/`. It currently uses:

- `lib/app/`: GoRouter setup and a responsive app shell.
- `lib/core/auth/`: Riverpod auth state/controller/repository, secure token
  storage, session restoration and unauthorized-session handling.
- `lib/core/network/`: a shared Dio client, bearer-token interceptor and
  `ApiException` mapping.
- `lib/core/config/`: build-time `API_BASE_URL` configuration and a backend
  connection setup screen.
- `lib/core/design/` and `lib/core/widgets/`: Material 3 theme, palette,
  spacing, form/button and loading/error widgets.
- `lib/features/auth/`: login and registration screens.
- `lib/features/catalogue/`: product and category models, repository and
  screens.
- `lib/features/inventory/`: stock list screen.
- `lib/features/transactions/`: purchase/sale repository, models and combined
  transaction screen.
- `lib/features/dashboard/`, `more/`, `settings/` and `shared/`: home,
  navigation links and placeholders.

Current working UI/API integration includes the email-based authentication
flow, product/category CRUD, a basic stock list, and basic purchase/sale
creation, editing, line mutations and void actions. The following modules
already have real backend APIs but still need Flutter screens/integration:
customers, suppliers, ledgers, customer/supplier payments, dashboard data,
date-range reports, shop profile editing, stock adjustments/movement history,
and PDF bill viewing/downloading.

The current Dart API models also lag the current API:

- `AuthUser.email` and the auth forms assume email is always present, while the
  backend permits mobile-only accounts and email-or-mobile login.
- `ShopProfile` only parses id/name/created_at; the shop response now includes
  owner and contact/profile fields.
- `Product` omits `product_code`, `brand`, `mrp`, `minimum_stock_level`,
  `opening_stock`, `gst_rate` and `image_url`.
- Transaction/stock models parse quantities and rates as integers and omit
  account IDs, payment totals, due date, discounts, tax, bill number, movement
  fields and other current response fields. The backend accepts decimal
  quantities (3 places), decimal rates (2 places), and returns Decimal-valued
  fields; update the Dart parsing/formatting before relying on these screens
  for all valid API data.
- The transaction UI currently sends the basic free-text party/date/line
  subset. It does not integrate linked customer/supplier IDs, initial
  payments, due dates, discounts, account payments, or bill PDFs.
- `/customers`, `/reports` and `/settings` are placeholders today. The home
  screen is identity/shortcut based and does not yet load the live dashboard.

Keep the existing Flutter architecture. Add feature repositories and typed
models under `lib/features/<feature>/data/`, screens under
`lib/features/<feature>/presentation/`, expose dependencies through Riverpod,
and register routes in `lib/app/app_router.dart`. Extend the responsive shell
rather than replacing it. Continue to route all requests through the shared
Dio client and secure token storage.

## 3. Product and database behavior the UI must reflect

The API reuses the shop-scoped `products` table and adds transaction, account,
payment, allocation, stock-movement and transaction-audit records. Relevant
entities include `Shop`, `User`, `Category`, `Product`, `PurchaseParent`,
`PurchaseChild`, `SaleParent`, `SaleChild`, `Customer`, `Supplier`,
`CustomerPayment`, `CustomerPaymentAllocation`, `SupplierPayment`,
`StockMovement` and `TransactionAuditEvent`.

Shop-owned records and foreign keys are tenant-scoped. The client must not
send a shop selector or use `shop_id` to choose data. A 404 may mean a record
does not exist in the authenticated shop.

Transaction calculations are server-authoritative. For each line, the
backend calculates gross amount from quantity × rate, rounds gross and
discount to cents using half-up rounding, applies the product's `gst_rate` to
the discounted amount, rounds tax to cents, and stores the resulting line
amount to four decimal places. Parent totals sum active line amounts. A client
preview is useful for data entry, but always replace it with the API response.
The line discount percentage is 0–100 with two decimal places. Purchase and
sale line quantities allow up to three decimals; rates allow up to two.

Stock is backed by the movement ledger. Balance includes opening stock,
purchase/sale movements, adjustments and correction/void movements. The stock
response also exposes purchase/sale quantity totals, adjustment quantity,
opening stock, minimum stock and low-stock status. Voided transactions are
excluded from active transaction totals; matching stock movements preserve
the correct balance.

Customer outstanding is the non-negative customer opening balance plus active
linked sales less recorded customer payments. Supplier outstanding is the
non-negative supplier opening balance plus active linked purchases less
supplier payments. A customer's credit limit is a warning, not a blocking
rule. Overdue balance is based only on sales with an explicitly provided due
date.

## 4. Navigation and information architecture

Use the existing phone bottom-navigation pattern, updated to expose the
principal workflows:

- **Home** — authenticated dashboard and quick actions.
- **Sales** — sale list, entry and detail.
- **Inventory** — stock overview, adjustments and movement history.
- **More** — Products, Categories, Purchases, Customers, Suppliers, Reports,
  Shop profile and Sign out.

On tablets, use the existing labelled navigation rail and wider constrained
content. A suitable rail is **Home, Sales, Purchases, Inventory, Accounts,
Reports, More**. The Accounts destination can open a customer/supplier
selector; do not make payment reversal or password recovery destinations.

Use nested routes/dialogs for create/edit/detail work; retain list context after
saving. Use the existing responsive threshold (840 dp) unless usability
validation gives a reason to adjust it.

## 5. Screen and workflow specifications

### 5.1 Backend connection, login and registration

**Backend connection:** Keep the existing setup route and build-time
`API_BASE_URL`. Verify the FastAPI root endpoint before continuing. This is
client configuration only; never expose database credentials.

**Login:** Support exactly one identifier per request: email or mobile number,
plus password. Call `POST /api/v1/auth/login`; store the returned bearer token
only in secure storage. Then load `GET /api/v1/auth/me` and
`GET /api/v1/shops/me`. On 401 clear the token and return to login. There is
no password reset/recovery endpoint; do not show a recovery action.

**Registration:** Fields: owner name, optional email, optional mobile number,
password, shop name, optional shop address and optional business category.
Require at least one of email/mobile; password is 8–128 characters. Call
`POST /api/v1/auth/register`; handle duplicate email/mobile (409) and sign in
after successful registration. The current Flutter form/model is email-only
and needs to be updated for mobile-only registration.

### 5.2 Home dashboard

Load `GET /api/v1/dashboard` for:

- `sales_today`, `purchases_today`
- `customer_outstanding`, `supplier_outstanding`
- `product_count`, `low_stock_count`
- `collections_today`

Provide shortcuts to New Sale, New Purchase, Inventory, Customers, Suppliers
and Products. Make each KPI tappable only where a corresponding destination
exists. Date basis is the backend's current UTC day; do not imply a
shop-configurable timezone until one exists.

**Contract note:** The route currently returns the service dictionary without
a response model. `DashboardResponse` in `app/schemas/business.py` does not
match that dictionary (`payments_collected_today` vs `collections_today` and
no `supplier_outstanding`). Before generating a strict client from OpenAPI,
align that schema with the actual route response. Do not silently substitute
one field name for the other.

### 5.3 Products and categories

**Products list/editor:** Use:

- `GET /api/v1/products?offset=&limit=&search=&category_id=&is_active=`
- `POST /api/v1/products`
- `GET /api/v1/products/{product_id}`
- `PATCH /api/v1/products/{product_id}`
- `DELETE /api/v1/products/{product_id}` (deactivates; not physical delete)
- `GET /api/v1/products/barcode/{barcode}` (lookup endpoint; no scanner
  hardware integration is included)

Fields: name (required), generated or supplied product code, optional brand,
category, barcode, optional MRP, minimum stock level, opening stock, GST rate,
optional image URL, selling price, optional purchase price, unit, active
status. Prices are nonnegative decimals with two places; quantity-like stock
fields allow three places; GST rate is 0–100%. `image_url` is only a URL field:
there is no image upload/storage endpoint. Barcode and product code uniqueness
are shop-scoped.

Keep inactive products visible through the status filter. Product DELETE is a
soft deactivation. Surface 409 duplicate barcode/code and 404 for inaccessible
category/product.

**Categories:** List, create, get, update and delete with:
`GET/POST /api/v1/categories`, `GET/PATCH/DELETE
/api/v1/categories/{category_id}`. List is a JSON array with offset/limit
(max 100). Category name is 1–100 characters. Confirm delete; a category
assigned to products is rejected with 409.

### 5.4 Inventory, adjustments and movement history

Use `GET /api/v1/stock?offset=&limit=&search=&category_id=&is_active=&low_stock_only=`.
Show product name/code/brand/barcode, category, unit, active status, selling
and purchase price, opening stock, purchased quantity, sold quantity,
adjustment quantity, balance, minimum stock and low-stock state. Search covers
name, barcode and product code. Support pagination and filters; low-stock
means current balance is less than or equal to `minimum_stock_level`.

Product detail can open a paginated movement history with
`GET /api/v1/stock/products/{product_id}/movements?offset=&limit=`. Show
movement type, signed quantity delta, reference, reason, timestamp and actor
when supplied.

Allow a stock adjustment using
`POST /api/v1/stock/products/{product_id}/adjustments` with
`{quantity_delta, reason}`. Delta must be nonzero, have at most three decimal
places, and reason must be 3–255 characters. The API rejects an adjustment
that would make stock negative (409). Adjustments are ledger entries; there
is no edit/delete/reversal endpoint, so require a confirmation and clearly
explain that correction requires a new compensating adjustment.

### 5.5 Customers and customer ledger

List/create/get/update:

- `GET /api/v1/customers?offset=&limit=&search=&is_active=`
- `POST /api/v1/customers`
- `GET /api/v1/customers/{customer_id}`
- `PATCH /api/v1/customers/{customer_id}`

The list is paginated (limit max 100), searches name/mobile and defaults to
active records. Create fields: name, mobile, address, customer type (`retail`
or `wholesale`), GSTIN, optional credit limit, opening balance, remarks.
Update also accepts `is_active`. Show outstanding, overdue balance,
credit-limit utilization/over-limit warning, and last transaction date from
the response. Deactivation is blocked with 409 while outstanding is positive.
Credit-limit exceedance is informational; do not block sale entry.

Ledger detail: `GET /api/v1/customers/{customer_id}/ledger` returns entries
with `entry_type`, `entry_id`, date, description, debit, credit, reference and
where relevant cancellation status. Customer opening balance and sales are
debits; payments are credits. The response is a list of dictionaries, not a
strongly typed page; parse defensively and keep server account summary as the
outstanding source of truth.

### 5.6 Suppliers and supplier ledger

List/create/get/update:

- `GET /api/v1/suppliers?offset=&limit=&search=&is_active=`
- `POST /api/v1/suppliers`
- `GET /api/v1/suppliers/{supplier_id}`
- `PATCH /api/v1/suppliers/{supplier_id}`

Fields: name, contact person, mobile, address, GSTIN, opening balance,
remarks, active status. Responses include outstanding. Deactivation with
positive outstanding is rejected with 409.

Ledger: `GET /api/v1/suppliers/{supplier_id}/ledger`. Supplier opening
balance and purchases are credits (amount owed by the shop); payments are
debits. Display cancellation state for voided transactions.

### 5.7 Sales and payments

**Sales list/detail/editor:** Use
`GET/POST /api/v1/sales`, `GET/PATCH /api/v1/sales/{sale_id}`,
`POST /api/v1/sales/{sale_id}/lines`,
`PATCH/DELETE /api/v1/sales/{sale_id}/lines/{line_id}`, and
`POST /api/v1/sales/{sale_id}/cancel`. Lists use offset/limit (max 100).

Header fields: optional free-text customer, optional linked `customer_id`,
sale date, optional due date, amount received and payment mode. Line fields:
product ID, quantity, sale rate and optional discount percent. Product GST
rate is applied by the backend; show it as inherited/read-only context and
show calculated discount/tax/amount. Sale products must be active and have
sufficient available stock. The backend rejects over-receipt and requires a
linked customer for a sale that is not fully paid. If a sale has lines and no
amount is supplied for an anonymous customer, the backend treats it as fully
received in cash. Never rely on client calculations for persisted values.

Response contains bill number, linked/free-text customer, due date, total,
amount received, balance due, cancellation data and lines including product
name, quantity, rate, discount/tax rates and amounts, and line amount. A
persisted bill number is backend generated.

**Additional customer payment:** Use
`POST /api/v1/customers/{customer_id}/payments` with positive amount, required
payment mode (`cash`, `upi`, `card`, `bank_transfer`, `other`), optional date,
reference, remarks and optional `sale_id`. If sale ID is absent, the backend
allocates to oldest due sales first (due date, sale date, ID). Payment cannot
exceed customer outstanding. There is no payment list/edit/delete/reversal
endpoint; the customer ledger is the read path.

### 5.8 Purchases and supplier payments

Use `GET/POST /api/v1/purchases`, `GET/PATCH
/api/v1/purchases/{purchase_id}`, `POST
/api/v1/purchases/{purchase_id}/lines`, `PATCH/DELETE
/api/v1/purchases/{purchase_id}/lines/{line_id}` and `POST
/api/v1/purchases/{purchase_id}/cancel`.

Header fields: optional free-text supplier, optional linked `supplier_id`,
purchase date, optional amount paid and payment mode. Line fields: product ID,
quantity, purchase rate, optional discount percent. The product GST rate is
applied by the backend. Show server line and parent totals after save.

Supplier payment entry uses
`POST /api/v1/suppliers/{supplier_id}/payments` with positive amount,
required payment mode, optional date/reference/remarks and optional
`purchase_id`. A supplied purchase ID links the payment to that purchase;
without it the payment is account-level. There is no payment reversal or edit
endpoint. The current `SupplierPaymentCreate` schema inherits a `sale_id`
field from the customer payment schema, but the supplier route/service does
not use it; do not expose or send `sale_id` for supplier payments.

### 5.9 Transaction history, audit and void controls

Transaction header and line updates are supported and return a full updated
parent. A line `DELETE` is a soft removal: it stamps cancellation metadata,
updates stock via a compensating movement, recalculates parent totals and
records a transaction-audit event. Show removed lines as historical entries
with cancellation state where returned; do not represent this endpoint as a
permanent database deletion.

Parent cancellation is an irreversible void and preserves records/stock
history. Require confirmation and optional reason. A sale with recorded
payments cannot be cancelled (409). A purchase with recorded payments cannot
be cancelled (409), and reversing its stock is rejected if stock has already
been sold such that the balance would go negative (409). Repeated void and
subsequent mutations on voided parents are rejected. Do not show restore,
payment reversal or paid-transaction cancellation actions.

The backend stores `TransactionAuditEvent` records, but no read/list API for
the audit-event table is registered. Show transaction and line cancellation
metadata returned by transaction APIs; do not design a full audit timeline
until a read endpoint exists.

### 5.10 Dashboard and reports

**Dashboard:** `GET /api/v1/dashboard` (see contract note above). Use its
actual metrics and server values. Empty values should be formatted as zeros
only when the API returns zero, not as mock placeholders.

**Sales report:** `GET /api/v1/reports/sales?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD`.
Response includes daily transaction counts/totals, product quantity/totals,
collections grouped by payment mode, date range and total sales.

**Purchase report:** `GET /api/v1/reports/purchases?start_date=&end_date=`.
Response includes daily counts/totals, date range and total purchases.

**Outstanding summary:** `GET /api/v1/reports/outstanding` returns customer
and supplier outstanding totals.

Ranges must be ordered and no longer than 366 days. Exclude cancelled
transactions as the backend does. Label `collections_by_payment_mode`
accurately as payment collections, not gross sales by tender.

### 5.11 Shop profile and PDF bill

**Shop profile:** Load `GET /api/v1/shops/me` and update with
`PATCH /api/v1/shops/me`. Editable fields: shop name, owner name, phone,
address, business category, GSTIN. Phone updates the user's mobile number;
duplicate mobile returns 409. Owner email is read-only. This is distinct from
auth registration. Do not expose shop ID as an editable field.

**PDF bill:** `GET /api/v1/sales/{sale_id}/bill.pdf` returns an
`application/pdf` attachment for a non-voided sale. Provide an in-app
preview/open or download flow after the Flutter client implements file
handling. Cancelled sales return 409. PDF uses the stored bill number,
shop/contact/GSTIN when available, customer, date, lines, discount/tax,
received and balance due. PDF text currently uses Latin-1 replacement for
unsupported glyphs. Native file sharing is not currently integrated in the
Flutter app; do not promise a Share action until that client capability is
implemented.

## 6. API integration conventions

All business endpoints use `Authorization: Bearer <access_token>`. The shared
Dio client should continue attaching the token centrally and clear it on 401.
Do not pass `shop_id` in requests. Use exact field names and send decimal
values as strings or exact decimal-safe values; do not use binary floating
point for money. Do not convert an invalid response into an empty success.

Handle 401 (clear session), 404 (missing/inaccessible tenant record), 409
(business conflict, duplicate contact, stock/payment/cancellation limits),
422 (input/date range validation), timeout/offline and malformed response.
Preserve form input on retry; refresh the returned parent/account/stock after
successful writes.

There are no routes for password recovery, account deletion, payment
reversal, transaction audit-event listing, product image upload, or payment
history outside the account ledger.

## 7. Design system and responsive behavior

Retain the existing minimal, professional Material 3 visual direction:

- Canvas `#F7F7F0`, surface `#FFFEFA`, primary green `#214F3E`, main text
  `#26352E`, secondary text `#737C74`, border `#E6E5DC`, error `#9A3D32`.
- Use the existing 4/8/12/16/24/32/48 spacing rhythm and palette in
  `lib/core/design/`.
- Prefer readable lists and focused forms over dashboards full of cards,
  decorative charts or gradients. Use text/icons as well as color for
  active/voided/low-stock/payment status.
- Phone: one-column layouts and bottom navigation; keep save and add-line
  actions reachable with the keyboard open.
- Tablet: labelled rail, bounded content width, wider ledgers/tables and
  split panes only where they improve entry speed.
- Respect safe areas, font scaling, screen readers and minimum 48 dp targets.
- Provide loading, refresh, empty, no-results, pagination, save-in-progress,
  success, validation, conflict and retryable network states.

## 8. Backend capabilities that must not be presented as implemented

- Password recovery/reset and email/SMS delivery.
- Editing, deleting or reversing recorded customer/supplier payments.
- Cancelling a sale or purchase with recorded payments.
- Purchase cancellation when stock reversal would create negative stock.
- A queryable audit-event timeline; only transaction/line metadata is
  currently available through the transaction APIs.
- Product photo upload/storage (only an optional URL field exists).
- Built-in barcode hardware scanning, WhatsApp integration, multi-shop
  switching, payment gateway, GST filing, loyalty or branch management.
- Native PDF sharing from Flutter (PDF generation/download endpoint exists;
  app-side file/share integration is still needed).

## 9. Recommended frontend implementation sequence

1. Reconcile Dart models and auth forms with nullable email/mobile and the
   expanded product, shop, transaction and stock contracts.
2. Replace the home placeholder with a typed dashboard repository/provider.
3. Add customers/suppliers, account details/ledgers and payment-entry flows.
4. Extend transaction forms for account links, payment totals/modes, due dates,
   decimal quantities/rates, discounts and server tax results; preserve paid
   transaction restrictions.
5. Extend inventory with opening/minimum stock, low-stock filter, adjustment
   entry and movement history.
6. Add report screens, shop profile editor and PDF open/download handling.
7. Remove or convert customer/reports/settings placeholders and update phone
   navigation/tablet rail to destinations that are actually available.
8. Add focused repository/widget tests for the new request/response models,
   error states and essential workflows; run `flutter analyze` and
   `flutter test`.
