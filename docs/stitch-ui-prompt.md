# Google Stitch Prompt — Dukaan Manager

Copy the prompt between the horizontal rules into Google Stitch. Stitch will
not have access to the local repository; all relevant product, backend and
Flutter context is included below.

---

Design a cohesive, polished **Android-first retail management and billing UI**
for **Dukaan Manager**, used by small shops in India. It should be fast for
daily data entry, dependable with financial records, and readable on phones
and tablets. Keep the current minimal, professional Material 3 direction:
clear hierarchy, restrained color, compact operational lists, simple forms,
and no decorative clutter.

## Product and implementation context

The backend is a working FastAPI + PostgreSQL application. Every business
request is authenticated with a JWT bearer token, and the server scopes data
to the user's shop. The existing Flutter client uses Riverpod, GoRouter, Dio,
secure token storage and a responsive navigation shell. It already has login,
registration, product/category CRUD, a basic inventory list, and basic
purchase/sale entry and editing. The design should extend that app rather than
suggest that all screens are brand new.

Existing Flutter architecture files are grouped under:

- `frontend/lib/app/` for routing and responsive navigation.
- `frontend/lib/core/` for auth, API client, configuration and design tokens.
- `frontend/lib/features/catalogue/` for products and categories.
- `frontend/lib/features/inventory/` and `transactions/` for current basic
  stock and transaction screens.

Customers, suppliers, account ledgers, payments, live dashboard metrics,
reports, shop profile editing, stock adjustments/movement history and PDF
bills have backend APIs but still need Flutter UI integration. The current
customer/reports/settings destinations are placeholders. Design those real
API-backed screens, but do not imply those Flutter screens are already wired.

## Visual system and responsive layout

- Professional retail tool, minimal and calm; prioritize task speed and
  readable information.
- Material 3 components, strong labels and clear numerical hierarchy.
- Canvas `#F7F7F0`, surface `#FFFEFA`, deep green `#214F3E`, main text
  `#26352E`, secondary text `#737C74`, border `#E6E5DC`, error `#9A3D32`.
  Sage `#E5EDE2` can indicate selected/positive context. Do not rely on color
  alone for active, low-stock, paid or voided status.
- Consistent 8/12/16/24/32 dp spacing rhythm, accessible contrast, and touch
  targets at least 48 dp.
- Phone widths 360–430 dp: one-column screens, bottom navigation, compact
  cards/lists, reachable primary actions with keyboard open.
- Tablets: labelled side navigation rail and wider bounded content. Use
  ledgers/tables where useful; do not stretch fields across an unusable width.
- Respect safe areas, font scaling, scroll, screen-reader semantics and
  keyboard-visible form layouts.
- Avoid gradients, illustrations, gratuitous animation, noisy backgrounds,
  large decorative KPI cards and mock charts.

## Navigation

Phone bottom navigation: **Home**, **Sales**, **Inventory**, **More**.

More opens **Products**, **Categories**, **Purchases**, **Customers**,
**Suppliers**, **Reports**, **Shop profile**, **Backend connection** and
**Sign out**. Tablet navigation rail may show **Home**, **Sales**,
**Purchases**, **Inventory**, **Accounts**, **Reports** and **More**.

Accounts opens a concise customer/supplier choice. Do not add a user/shop
switcher; the authenticated backend chooses the tenant.

## Screens to design

### 1. Backend connection and authentication

**Backend connection:** A simple screen for entering/verifying the API base
URL. Explain USB `adb reverse` and local network setup only as developer
connection guidance; never display database credentials.

**Login:** One identifier field accepting email or mobile number, password
field with show/hide, sign-in button, and registration link. The API requires
exactly one email or mobile number. Include invalid credential, connection,
loading and retry states. Do not show “Forgot password” or password recovery:
no recovery endpoint/provider exists.

**Registration:** Owner name, shop name and password are required; email and
mobile are individually optional but at least one must be supplied. Include
optional shop address and business category. Password is 8–128 characters.
After successful registration, guide the user to sign in. Show duplicate
email/mobile conflict states.

### 2. Home dashboard

Design a practical business overview, not a marketing dashboard. It is backed
by `GET /api/v1/dashboard` and can show:

- Sales today and purchases today.
- Customer and supplier outstanding balances.
- Active product count and low-stock count.
- Customer payments collected today.

Use compact summary rows/cards and provide actions to open Sales, Purchases,
Inventory, Products, Customers and Suppliers. Make values clickable only when
they navigate to an implemented screen. Do not invent margins/profit,
forecasting, cash drawer, taxes due or sales charts; they are not returned by
the dashboard API.

### 3. Product catalogue and categories

Product list: search by name, barcode or product code; filter category and
active status; paginate. Show name, code, category, brand, barcode, unit,
selling/purchase price, MRP and active state. Product editor fields supported
by the API:

- Name; optional product code (backend can generate one), brand and category.
- Barcode, optional MRP, unit, selling price and optional purchase price.
- Opening stock, minimum stock level, GST rate and optional image URL.
- Active/inactive status.

Keep values readable and grouped: identity, pricing/tax, stock defaults.
Opening stock and minimum level allow up to three decimals; prices and MRP
allow two; GST rate is 0–100%. `image_url` is a URL only: do not create an
image-upload flow. Barcode lookup exists, but do not show hardware scanner
functionality unless separately implemented.

Category screen: list, add/edit name, delete confirmation. If in use, show the
backend's 409 conflict and preserve the category.

### 4. Inventory, stock adjustment and movement history

Inventory list uses the stock API. Search product name/code/barcode, filter
category, active status and low-stock-only. Show product identity, category,
unit, opening stock, purchased quantity, sold quantity, adjustments, balance,
minimum stock and low-stock badge. Display quantities with up to three
decimals; never hide negative results or assume zero balance means an
unavailable product.

Product stock detail opens a movement timeline with date, movement type,
signed quantity, source/reference, reason and actor when available.

Adjustment form: signed quantity delta and required reason. Negative
adjustments cannot take balance below zero; the API rejects that with a
conflict. Adjustments are recorded in the ledger and have no edit/delete
endpoint. Confirm clearly and say corrections require a new compensating
adjustment. Do not add stocktake or adjustment reversal controls.

### 5. Sales

Sales list/detail: backend-generated bill number, customer/account, date,
optional due date, total, amount received, balance due and voided status.
Expand each transaction to show product lines, quantity, rate, discount, tax
and calculated line amount. Include PDF preview/open/download for non-voided
sales.

New sale form:

- Optional linked customer picker from active customers; allow optional
  customer free text if not linked.
- Sale date and optional due date.
- Multiple lines: active product, quantity (up to 3 decimals), rate (up to 2
  decimals), discount percent.
- Show product GST rate as inherited/read-only; preview line amount and total.
- Optional amount received and payment mode when entering an initial payment.
- Show total, received and balance due returned by the backend after save.

Server calculates totals using decimal arithmetic: gross amount, percentage
discount, product GST applied after discount, then line/parent total. The
backend rejects inactive products, insufficient stock, overpayment, and
partial credit sales without a linked customer. For anonymous sales with
lines and no explicit amount received, the backend treats the sale as fully
paid in cash.

Header/line editing should refresh server-calculated values. Provide explicit
line-removal confirmation; removed lines are retained as cancelled history.
Use a strong void confirmation and optional reason. A sale with any recorded
payment cannot be voided; make the control unavailable/disabled with a clear
explanation. Do not show payment reversal or restore actions.

### 6. Purchases

Purchase list/detail: optional linked supplier/free-text supplier, date,
total, amount paid, outstanding amount, active/voided status and lines.

New purchase form:

- Optional linked supplier picker or free-text supplier.
- Purchase date.
- Multiple product lines with product, quantity (up to 3 decimals), rate
  (up to 2 decimals), discount percentage and inherited product GST.
- Optional amount paid and payment mode.
- Show server-calculated total, paid and outstanding values.

Support header and line updates. Removed lines remain as cancelled history.
Void is unavailable for purchases with recorded payments. For unpaid purchase
voids, the backend can still reject the action when reversing stock would
make stock negative because some quantity has already been sold. Display that
conflict without pretending the purchase was voided.

### 7. Customers, suppliers and account ledgers

**Customers list/detail/editor:** name, mobile, address, retail/wholesale,
GSTIN, optional credit limit, opening balance, remarks, active status,
outstanding, overdue, credit utilization and last transaction date. Search by
name/mobile. Positive customer opening balance means the customer owes the
shop. Credit limit is a warning, not a sale blocker. Deactivation is blocked
while outstanding is positive.

Customer ledger: opening balance and sales as debit; received payments as
credit. Include dates, description, references, transaction state and a clear
outstanding summary.

**Suppliers list/detail/editor:** name, contact person, mobile, address,
GSTIN, opening balance, remarks, active status and outstanding. Positive
supplier opening balance means the shop owes the supplier. Deactivation is
blocked while outstanding is positive.

Supplier ledger: opening balance and purchases as credit; payments made as
debit. Show voided transactions as voided, not active liabilities.

### 8. Payments

Customer payment form: positive amount, required mode (Cash, UPI, Card, Bank
transfer, Other), optional date/reference/remarks and optional target sale.
When no sale is selected, the backend allocates to oldest due sales first;
due-date ordering is used only when a due date was explicitly entered.
Amounts cannot exceed outstanding.

Supplier payment form: same amount/mode/date/reference/remarks, optional
target purchase. Show account outstanding and target purchase outstanding
when selected.

Payment records cannot be edited, deleted or reversed by the current API.
Never provide a payment reversal action or imply that a payment can be
corrected in place. The account ledger is the available read view.

### 9. Reports

Date range selector with inclusive start/end dates; maximum range 366 days.

- Sales report: daily transaction count/total, sales by product quantity and
  total, total sales, and customer payment collections grouped by mode.
- Purchase report: daily transaction count/total and total purchases.
- Outstanding report: customer and supplier outstanding totals.

Exclude cancelled transactions as the API does. Label collections as received
payments; do not label them gross sales by payment mode. Do not invent
profit/margin, tax filing or forecast reports.

### 10. Shop profile and account

Shop profile can show/edit shop name, owner name, phone, address, business
category and GSTIN. Owner email is read-only. Phone changes can conflict if
already registered. Do not expose shop ID or tenant selector. Sign out remains
available.

### 11. PDF bill

Provide a printable document preview/open/download view powered by
`GET /api/v1/sales/{sale_id}/bill.pdf`. The generated PDF contains shop name
and optional address/phone/GSTIN, bill number, sale date, customer text,
active lines, discount/tax, total, received and balance due. Cancelled sales
have no payable bill. The current Flutter project does not yet include
file-sharing integration; do not make a Share button appear functional until
that client capability exists. Some glyphs outside Latin-1 may be replaced in
the current generated PDF.

## Interaction, validation and error states

- Every data-backed list: loading, refresh, empty, no filter matches,
  pagination, retryable failure.
- Every form: inline validation, submit progress, disabled duplicate submit,
  preserved input after safe retry, success acknowledgement and API errors.
- Show 401 by clearing the session and returning to login; show 404 for
  missing/inaccessible shop data; show 409 for duplicate records, account
  balances, stock limits, paid voids or invalid cancellation; show 422 near
  invalid input/date range.
- Use server results as authoritative after every write. Use exact decimal
  display and do not round away the backend's three-decimal quantities.
- Never show JWTs, database details, stack traces or a client-controlled
  `shop_id`.

## Backend/API boundaries and unsupported actions

The active API groups are `/api/v1/auth`, `/api/v1/shops`,
`/api/v1/categories`, `/api/v1/products`, `/api/v1/customers`,
`/api/v1/suppliers`, `/api/v1/purchases`, `/api/v1/sales`,
`/api/v1/stock`, `/api/v1/dashboard` and `/api/v1/reports`.

Do not present these as working:

- Password recovery/reset (no endpoint or delivery provider).
- Payment edit, delete, reversal or refund (no API).
- Cancellation of paid sale/purchase (backend rejects it).
- Cancellation of a purchase if reversing stock would create a negative
  balance.
- Full audit-event timeline (audit records are stored, but no read API is
  registered).
- Product image upload, native barcode scanning, WhatsApp, GST filing,
  branches, loyalty, gateway payments or shop switching.
- PDF native sharing in the existing Flutter app; only PDF generation is
  currently available from the backend.

One backend contract detail: the dashboard route currently returns
`collections_today` and `supplier_outstanding`, while the unused
`DashboardResponse` schema has a different collections field name and omits
supplier outstanding. Do not base a generated client on the stale schema
without aligning it to the route response.

## Deliverable

Generate a consistent Android phone/tablet screen set and reusable component
language for the complete backend-supported product: auth, home/dashboard,
products, categories, inventory/adjustments/movements, sales, purchases,
customers, suppliers, ledgers, payment entry, reports, shop profile and PDF
bill viewing. Keep clear visual distinctions between current Flutter screens
and screens that still require implementation. Do not fabricate data or
controls for unsupported features.

---
