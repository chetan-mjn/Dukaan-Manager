# Lovable Prompt — Dukaan Manager Flutter Frontend

Copy this prompt into Lovable. It is self-contained and does not assume access
to the local repository.

---

Build and specify a polished **Android-first Flutter/Dart application** for
**Dukaan Manager**, a professional retail-management app for small shops in
India. The existing backend is the source of truth. Do not invent endpoints,
fields, calculations or success states, and do not replace Flutter with a web
stack.

## 1. Existing project and architecture

The project has:

- **Backend:** Python FastAPI REST API.
- **Database/ORM/migrations:** PostgreSQL, SQLAlchemy and Alembic.
- **Client:** Flutter/Dart, Riverpod state management, GoRouter navigation,
  Dio HTTP client, Flutter secure storage and Material 3.
- **JWT:** signed bearer access token, sent as
  `Authorization: Bearer <access_token>`.

The current Flutter source is organized under `frontend/lib/`:

- `app/`: `app_router.dart`, responsive app shell and app bootstrap.
- `core/auth/`: auth controller/repository/state, auth models, secure token
  storage and unauthorized-session handler.
- `core/network/`: shared Dio client/interceptor and API exception mapping.
- `core/config/`: build-time `API_BASE_URL` and backend setup screen.
- `core/design/`, `core/widgets/`: theme, palette, spacing and reusable
  controls/state widgets.
- `features/auth/`: login and registration.
- `features/catalogue/`: product and category screens/repository/models.
- `features/inventory/`: current stock list.
- `features/transactions/`: existing basic purchase/sale flow.
- `features/dashboard/`, `features/more/`, `features/settings/` and
  `features/shared/`: home, navigation and placeholders.

Existing UI already connects to auth, product/category CRUD, basic inventory
and basic purchase/sale listing, entry, header/line edits and voiding. Extend
these screens and preserve current patterns; do not rebuild unrelated layers.
Backend APIs for customers, suppliers, ledgers, payments, dashboard data,
reports, shop profile, stock adjustments/movements and PDF bills exist but
still need Flutter integration. Current customer/reports/settings destinations
are placeholders.

The existing Dart models need expansion to match the current backend:

- Auth email is nullable and mobile-only registration/login is supported;
  current auth models/forms assume email is always present.
- Shop response includes contact/profile details not currently parsed.
- Product has extra code, brand, MRP, opening/minimum stock, GST rate and
  image URL fields.
- Quantity is Decimal with up to 3 places; rates/prices allow 2 places.
  Existing transaction and stock Dart models parse quantity/rate as `int`.
- Transaction response has customer/supplier IDs, bill number, payment
  amounts, balance, due date, discount/tax and cancellation metadata.
- Existing transaction requests do not yet include linked accounts, initial
  payment, due date or discounts.

Use typed models and feature repositories under
`frontend/lib/features/<feature>/data/`, Riverpod providers, GoRouter routes,
and the shared Dio client. Keep JWT storage secure. Do not log tokens or send
`shop_id` as a user-selectable tenant. Do not change backend source, schema,
migrations or business behavior.

## 2. Database-backed entities and business rules

Relevant SQLAlchemy entities include `shops`, `users`, `categories`,
`products`, `purchase_parents`, `purchase_children`, `sale_parents`,
`sale_children`, `customers`, `suppliers`, `customer_payments`,
`customer_payment_allocations`, `supplier_payments`, `stock_movements` and
`transaction_audit_events`.

All rows and important foreign-key relationships are shop-scoped. The backend
derives the shop from the authenticated user. Never add shop ID fields to
forms, filters or tenant switching.

Product fields include name, product code, brand, category, barcode, MRP,
minimum stock level, opening stock, GST rate, image URL, selling/purchase
price, unit and active status. Product code can be generated; barcode and
product code must be unique within the authenticated shop. The image field is
only a URL; there is no upload/storage API.

Transaction line calculations are performed by the backend with Decimal:

1. `gross = quantity × rate`, rounded half-up to cents.
2. `discount = gross × discount_percent / 100`, rounded half-up to cents.
3. Apply the product's `gst_rate` to the discounted amount; tax rounds
   half-up to cents.
4. `line_amount = discounted_amount + tax`, stored to four decimal places.
5. Parent total is the sum of non-cancelled child amounts.

The client may show previews but must refresh and display returned server
amounts after every write. Quantities allow 3 decimal places; rates allow 2.
Discount is 0–100% with 2 decimals.

Stock balance is based on movements: opening stock + purchase movements -
sale movements + adjustments/corrections. Voids and line removals write
compensating movement history. Sale entry requires active products and
sufficient stock. Stock adjustments cannot create negative stock.

Customer outstanding is `max(opening_balance + active linked sales -
customer payments, 0)`. Supplier outstanding is
`max(opening_balance + active linked purchases - supplier payments, 0)`.
Positive customer opening balance means the customer owes the shop; positive
supplier opening balance means the shop owes the supplier. Credit limit is a
warning only. Overdue is based only on explicitly entered due dates.

## 3. Exact API contracts

All routes below are under the configured backend base URL. Except health
checks, authenticated routes require the bearer token. FastAPI validation
errors are JSON with `detail`; decimal fields may serialize as JSON strings.
Parse monetary and quantity values without binary floating-point rounding.

### Health and authentication

- `GET /` → `{"message":"Dukaan Manager API is running!"}`. Used to verify
  backend connectivity.
- `POST /api/v1/auth/register`
  - Request: `{name, email?, mobile_number?, password, shop_name,
    shop_address?, business_category?}`.
  - Name/shop name required; email and mobile are individually optional but
    at least one must be supplied. Password length 8–128.
  - Response: `{id,name,email,mobile_number,shop_id,role}`; email may be null.
  - Duplicate email/mobile → 409.
- `POST /api/v1/auth/login`
  - Request: exactly one of `{email,password}` or
    `{mobile_number,password}`.
  - Response: `{access_token,token_type:"bearer",expires_in}`.
  - Invalid credentials → 401.
- `GET /api/v1/auth/me` → `{id,name,email,mobile_number,shop_id,role}`.
- `GET /api/v1/shops/me` → shop id/name/contact/address/business category/
  GSTIN/creation date and owner name/email/mobile.
- `PATCH /api/v1/shops/me` accepts any subset of
  `{name,owner_name,phone,address,business_category,gstin}` and returns the
  updated shop response. Phone maps to the user's mobile; duplicate mobile
  → 409. Owner email is read-only.

There is **no** password recovery/reset endpoint or delivery provider.

### Categories and products

- Categories: `GET /api/v1/categories?offset=&limit=` (JSON array, max limit
  100); `POST /api/v1/categories` with `{name}`; `GET/PATCH/DELETE
  /api/v1/categories/{category_id}`. Name 1–100 chars. Delete of an assigned
  category → 409; DELETE success is 204.
- Products: `GET /api/v1/products?offset=&limit=&search=&category_id=&is_active=`
  returns `{items,total,offset,limit}` (max limit 100; active defaults true).
  Search includes name/barcode/product code.
- `POST /api/v1/products` body fields:
  `{name,product_code?,brand?,category_id?,barcode?,mrp?,
  minimum_stock_level?,opening_stock?,gst_rate?,image_url?,selling_price,
  purchase_price?,unit}`.
- `GET /api/v1/products/{product_id}`,
  `GET /api/v1/products/barcode/{barcode}`,
  `PATCH /api/v1/products/{product_id}`,
  `DELETE /api/v1/products/{product_id}`. Product DELETE deactivates; it does
  not physically remove the record.
- Product response includes all fields above plus id, shop_id, is_active,
  created_at and updated_at. Product price/MRP fields: nonnegative, max 2
  decimal places. Quantities: nonnegative, max 3 decimal places. GST rate
  range: 0–100. Barcode max 100, product code max 64.

### Customers and suppliers

Customers:

- `GET /api/v1/customers?offset=&limit=&search=&is_active=` returns
  `{items,total,offset,limit}`; max limit 100; searches name/mobile and
  defaults to active.
- `POST /api/v1/customers` body:
  `{name,mobile_number?,address?,customer_type:"retail"|"wholesale",
  gstin?,credit_limit?,opening_balance?,remarks?}`.
- `GET/PATCH /api/v1/customers/{customer_id}`. PATCH can also set
  `is_active`.
- Response includes identity/contact, opening balance, credit limit,
  `outstanding_balance`, `overdue_balance`, `credit_limit_utilization`,
  `is_over_credit_limit`, last transaction date and timestamps.
- `GET /api/v1/customers/{customer_id}/ledger` returns a list of entries:
  `{entry_type,entry_id,date,description,debit,credit,reference,cancelled?}`.
- `POST /api/v1/customers/{customer_id}/payments` body:
  `{amount,payment_mode,payment_date?,reference?,remarks?,sale_id?}`.
  Amount must be positive, mode required (`cash`, `upi`, `card`,
  `bank_transfer`, `other`). It cannot exceed outstanding. With sale_id it
  allocates to that customer's active sale; without it, payment is allocated
  oldest due/sale date/ID first.

Suppliers:

- `GET /api/v1/suppliers?offset=&limit=&search=&is_active=` returns the same
  page shape; search includes name/mobile/contact person.
- `POST /api/v1/suppliers` body:
  `{name,contact_person?,mobile_number?,address?,gstin?,opening_balance?,
  remarks?}`.
- `GET/PATCH /api/v1/suppliers/{supplier_id}`; PATCH can set `is_active`.
- Response includes identity/contact, opening balance,
  `outstanding_balance`, active status and timestamps.
- `GET /api/v1/suppliers/{supplier_id}/ledger` returns the ledger entry shape.
- `POST /api/v1/suppliers/{supplier_id}/payments` body:
  `{amount,payment_mode,payment_date?,reference?,remarks?,purchase_id?}`.
  If purchase_id is present, it must belong to this supplier and payment may
  not exceed that purchase balance; otherwise it is an account-level payment.
  The current Pydantic schema inherits a `sale_id` field from the customer
  payment schema, but the supplier route/service ignores it; never send or
  present `sale_id` on this form.

Duplicate mobile → 409. Deactivation is rejected with 409 when an account has
positive outstanding. Customer credit-limit excess is informational, not a
rejection.

### Purchases and sales

Shared parent/line APIs (list pages use `{items,total,offset,limit}`, max
limit 100):

- Purchases: `GET/POST /api/v1/purchases`,
  `GET/PATCH /api/v1/purchases/{purchase_id}`,
  `POST /api/v1/purchases/{purchase_id}/lines`,
  `PATCH/DELETE /api/v1/purchases/{purchase_id}/lines/{line_id}`,
  `POST /api/v1/purchases/{purchase_id}/cancel`.
- Sales: `GET/POST /api/v1/sales`,
  `GET/PATCH /api/v1/sales/{sale_id}`,
  `POST /api/v1/sales/{sale_id}/lines`,
  `PATCH/DELETE /api/v1/sales/{sale_id}/lines/{line_id}`,
  `POST /api/v1/sales/{sale_id}/cancel`.

Purchase create body:

```json
{
  "supplier": "optional display name",
  "supplier_id": 12,
  "purchase_date": "2026-12-20T10:00:00",
  "amount_paid": "100.00",
  "payment_mode": "cash",
  "lines": [
    {
      "product_id": 34,
      "purchase_qty": "2.500",
      "purchase_rate": "15.25",
      "discount_percent": "5.00"
    }
  ]
}
```

Sale create body:

```json
{
  "customer": "optional display name",
  "customer_id": 18,
  "sale_date": "2026-12-20T10:00:00",
  "due_date": "2026-12-30T00:00:00",
  "amount_received": "20.00",
  "payment_mode": "upi",
  "lines": [
    {
      "product_id": 34,
      "sale_qty": "1.250",
      "sale_rate": "25.00",
      "discount_percent": "0.00"
    }
  ]
}
```

Line create requires product_id, positive quantity (max 3 decimals), rate
(nonnegative, max 2 decimals); discount defaults to zero and is 0–100%. The
backend derives the line tax rate from the product's GST rate. Header account
IDs are optional; free-text customer/supplier remain supported.

Purchase header also accepts `amount_paid` and optional payment mode. Sale
header also accepts `amount_received`, payment mode and due date. A purchase
payment requires a linked supplier. A sale with partial payment requires a
linked customer. An anonymous sale with lines and omitted amount_received is
treated as fully received in cash. Amount received cannot exceed total.
Sales require active products and sufficient stock; purchase entry does not
use the sale stock rule.

Parent responses include:

- Purchase: `{id,shop_id,supplier,supplier_id,purchase_date,total,
  amount_paid,outstanding_amount,cancelled_at,cancellation_reason,children}`.
- Sale: `{id,shop_id,customer,customer_id,bill_number,sale_date,due_date,
  total,amount_received,balance_due,cancelled_at,cancellation_reason,children}`.
- Child responses include id/product id/name, quantity/rate, discount percent,
  tax rate, discount/tax amounts, calculated line amount and cancellation
  metadata.

PATCH returns the updated parent; line DELETE is a soft removal with
cancellation metadata, a compensating stock movement and recalculated total.
Transaction audit events are recorded for changes, but there is no API to
query the audit-event table.

`POST /api/v1/{purchases|sales}/{id}/cancel` accepts `{reason?}`. Voids are
irreversible. Cancellation with recorded payments is rejected with 409. A
purchase cancellation is also rejected if reversing the stock would make
balance negative. Repeated void and further edits to voided parents return
409. Do not add a restore or payment-reversal action.

### Inventory and stock movements

- `GET /api/v1/stock?offset=&limit=&search=&category_id=&is_active=&low_stock_only=`
  returns `{items,total,offset,limit}`.
- Each item includes:
  `{product_id,product_name,category_id,category_name,product_code,brand,
  barcode,unit,is_active,selling_price,purchase_price,opening_stock,
  minimum_stock_level,gst_rate,total_purchase_qty,total_sale_qty,
  adjustment_qty,balance_stock,is_low_stock}`.
- Low-stock is `balance_stock <= minimum_stock_level`.
- `POST /api/v1/stock/products/{product_id}/adjustments` body:
  `{quantity_delta,reason}`. Delta must be nonzero (max 3 decimals), reason
  3–255 characters. A resulting negative stock balance is rejected with 409.
- `GET /api/v1/stock/products/{product_id}/movements?offset=&limit=` returns
  `{items,total,offset,limit}`; movement items include id, product, signed
  quantity, type, reference, reason, actor and timestamp.
- Adjustments/movements have no edit/delete API; corrections require a new
  compensating adjustment.

### Dashboard, reports, profile and PDF

- `GET /api/v1/dashboard` currently returns
  `{sales_today,purchases_today,customer_outstanding,supplier_outstanding,
  product_count,low_stock_count,collections_today}`.
- **Known contract drift:** this route returns a service dictionary without
  `response_model`; `DashboardResponse` in the schema module uses
  `payments_collected_today` and omits supplier_outstanding. Align the schema
  before generating strict OpenAPI client models; do not silently rename
  fields in the UI.
- `GET /api/v1/reports/sales?start_date=YYYY-MM-DD&end_date=YYYY-MM-DD`
  returns range, daily counts/totals, product quantities/totals,
  collections_by_payment_mode and total_sales.
- `GET /api/v1/reports/purchases?start_date=&end_date=` returns range, daily
  counts/totals and total_purchases.
- `GET /api/v1/reports/outstanding` returns customer_outstanding and
  supplier_outstanding.
- Date range must be ordered and no longer than 366 days. Cancelled
  transactions are excluded. Collections by mode are customer payment
  collections, not gross sales by tender.
- `GET /api/v1/shops/me` and `PATCH /api/v1/shops/me` provide shop profile;
  editable fields are name, owner_name, phone, address, business_category,
  gstin. Owner email is read-only.
- `GET /api/v1/sales/{sale_id}/bill.pdf` returns an application/pdf attachment
  for a non-cancelled sale. It includes shop/contact/GSTIN when available,
  bill number, customer/date, line discount/tax, totals, received and balance
  due. Cancelled bill → 409. The PDF generation substitutes some glyphs
  outside Latin-1. Backend PDF generation exists, but native Flutter
  download/share is not yet integrated.

## 4. Proposed Flutter information architecture

Phone bottom navigation: **Home**, **Sales**, **Inventory**, **More**.
More: Products, Categories, Purchases, Customers, Suppliers, Reports, Shop
profile, Backend connection and Sign out.

Tablet rail: Home, Sales, Purchases, Inventory, Accounts, Reports, More.
Use account tabs/selector to reach customer and supplier lists.

Implement/extend these screens:

1. Login, registration and backend setup; support email or mobile auth.
2. Live home dashboard with backend metrics and workflow shortcuts.
3. Product/category lists and editors with all API fields.
4. Inventory with filters, low-stock status, product stock detail, adjustments
   and movement history.
5. Sales/purchase lists and transaction details/editors including linked
   accounts, payment entry at create, decimal lines, discounts/tax, totals and
   safe void states.
6. Customer/supplier lists, details, editor, ledger and payment-entry flows.
7. Date-range sales/purchases/outstanding reports.
8. Shop-profile editor and PDF open/download screen.

Use Riverpod repositories/providers for each domain. Keep API serialization in
typed models and repositories; keep form state and presentation in screens.
After a mutation, use the returned record as the authoritative update and
refresh affected inventory/account/dashboard summaries. Centralize auth/error
handling in the existing Dio interceptor and `ApiException` path. Keep a safe
retry affordance and preserve entered values after recoverable failures.

## 5. Design and interaction

- Minimal, modern, professional shop-management design. Material 3; no
  gradients, decorative illustrations, animated financial numbers or fake
  analytics.
- Existing palette: canvas `#F7F7F0`, surface `#FFFEFA`, primary `#214F3E`,
  text `#26352E`, secondary `#737C74`, border `#E6E5DC`, error `#9A3D32`.
- 8/12/16/24/32 dp spacing; 48 dp touch targets; readable tables on tablet and
  stacked cards on phone.
- Use loading, empty, no-search-results, pagination, success, inline
  validation, conflict and retryable network states.
- Show 401 by clearing token and returning to login; 404 as missing or
  inaccessible shop data; 409 as a business conflict; 422 as invalid input.
- Use decimal-safe formatting. Never present client preview totals as final;
  refresh from backend after save.
- Mark voided transactions and removed lines in history. Require strong
  confirmation for irreversible void/stock adjustment/line removal.
- Paid transactions cannot be voided. Do not offer payment reversal.

## 6. Explicitly unavailable or out of scope

Do not implement, mock or label as live:

- Forgot-password/reset, SMS/email recovery or OTP (no endpoint/provider).
- Payment edit, delete, reversal or refund (no API).
- Cancellation of paid sales or purchases (backend rejects it).
- Purchase cancellation when stock reversal would create negative balance.
- Audit-event viewer (records exist, but no read route is registered).
- Product image upload/storage (only `image_url` exists).
- Native barcode scanning, WhatsApp, GST filing, loyalty, branches,
  multi-shop switching or payment gateway.
- Native PDF sharing until the Flutter file/share integration is added.

Do not modify backend source, database schema, Alembic migrations or API
behavior. Do not hardcode shop IDs or fabricate API responses.

---
