# Dukaan Manager — Team Review Architecture and Requirements

**Status:** Proposed; no implementation approval implied
**Scope:** Android-first Flutter client and the existing FastAPI backend
**Current repository state:** Backend foundation, authentication, shop profile,
categories, and products exist. No Flutter project, `pubspec.yaml`, stock
ledger, customers, suppliers, sales, purchases, or payments exist in the
repository yet.

This document records the proposed design for team review. It does not change
application code or database schema. The formal assignment requirements and
Flutter/backend contracts should be confirmed by the team before implementation.

## MVP development principle

Deliver the essential shop workflows in small, testable increments. Prefer
simple business rules that are easy for shopkeepers to understand and easy for
the team to verify. Keep records and relationships extensible, but do not build
future capabilities before the MVP needs them.

The MVP should prioritize authentication/shop profile, catalogue, auditable
stock tracking, customers/suppliers, basic sales and purchases, payment
history, cancellation/refund records, and essential dashboard summaries.
Advanced GST compliance, offline synchronization, split-tender payment
workflows, advanced analytics, and inventory enhancements such as batch/expiry
or multi-location stock are later iterations unless the guide or assignment
requires them sooner.

For each feature, distinguish an extensible data model from the first-release
behavior. Do not introduce a more complex workflow merely because the model
could eventually support it. Review foundational business rules and
relationships with the team before creating or changing migrations.

## 1. Visual direction from the supplied references

The images establish a useful visual direction rather than screen specifications:

- Warm off-white backgrounds, deep green primary actions and headings, with
  sage, muted yellow, soft coral, and lavender accents.
- Rounded cards and controls, generous spacing, clear labels, modest icon use,
  and strong contrast for important values.
- Onboarding and login are calm and simple; the dashboard foregrounds revenue,
  business KPIs, quick actions, weekly sales activity, and low-stock alerts.
- The dashboard reference uses a four-item phone navigation bar. Use that as
  inspiration, while ensuring every required feature remains reachable.

The supplied attachments do not contain a stock-adjustment or inventory-audit
screen. The audit requirements below therefore define a proposed screen from
the written requirements rather than extrapolating one from those images.
All displayed dashboard figures must come from APIs, not sample values in the
production UI.

## 2. Architecture

### Backend

Continue the existing layered FastAPI architecture:

- `app/api/routes/`: versioned REST endpoints and HTTP status mapping.
- `app/schemas/`: Pydantic request/response validation and OpenAPI contracts.
- `app/services/`: business use cases and shop-scoped queries.
- `app/models/`: SQLAlchemy models and database constraints.
- `app/database/`: session and transaction lifecycle.
- Alembic migrations for every persistent schema change.

Derive `shop_id` from the authenticated user. Enforce tenant boundaries in
queries and, where practical, in composite foreign keys as well. Do not accept
client-supplied shop ownership as authority.

Before multi-record workflows, establish explicit transaction ownership:
one application use case owns one database transaction; subordinate service
operations do not commit independently. Checkout, refunds, purchases, and
stock adjustments must either persist all linked records or none.

### Flutter

Create a Flutter application alongside the existing backend; do not move or
replace backend files. Proposed feature-first structure:

```text
lib/
  app/                 # App bootstrap, router, theme, responsive shell
  core/
    api/               # API client, auth headers, error mapping
    auth/              # Secure token/session lifecycle
    design/            # Tokens and shared components
  features/
    auth/
    dashboard/
    catalogue/
    inventory/
    customers/
    suppliers/
    sales/
    purchases/
    reports/
    settings/
```

Each feature separates API/data sources, models/repositories, state, and
presentation. Proposed packages for team confirmation: `go_router` for
navigation, a centralized HTTP client with bearer-token interception,
`flutter_riverpod` for feature state, and platform-secure token storage.
Select and pin packages when Flutter setup is approved.

Keep repository interfaces compatible with a future local cache. Do not add
offline synchronization until separately approved.

## 3. Proposed database model

All monetary columns use PostgreSQL `NUMERIC` and Python `Decimal`. Quantities
use a fixed-precision numeric type; never use floating-point arithmetic for
money or stock.

### Existing records

- `shops`, `users`, `categories`, `products` remain the foundation.
- Product catalogue fields already present include name, optional barcode and
  category, purchase/selling price, unit, active state, and timestamps.
- The product schema must be extended by migration to support the agreed
  catalogue fields below. Do not rewrite applied migrations.
- Keep barcode uniqueness within a shop. Add the same shop-scoped uniqueness
  rule for SKU/product code when present.

### Product fields

| Field | Proposed meaning |
|---|---|
| SKU / product code | Shop-assigned identifier for searching, labels, and reports; distinct from barcode. Optional or required is a team decision. |
| Barcode | Optional scanned identifier, unique within a shop when present. |
| Name | Human-readable product name. |
| Brand | Optional manufacturer/brand label. |
| Category | Optional category belonging to the same shop. |
| Unit of measurement | Canonical stock/sale unit, e.g. `piece`, `kg`, `g`, `litre`, or `pack`. |
| MRP | Optional maximum retail price per base unit. |
| Purchase price | Current/default cost per base unit; historical purchase item costs are snapshotted separately. |
| Selling price | Current/default price per base unit. |
| GST rate | Product tax rate, snapshotted on each sale/purchase line. |
| Stock quantity | Current on-hand quantity, updated only through stock-affecting use cases. |
| Minimum stock level | Threshold used for low-stock reports and dashboard alerts. |
| Active state | Deactivation hides a product from new billing by default; it does not erase its history. |

### Inventory and audit

`stock_movements` is append-only and records:

- shop, product, movement type/source, and optional source record;
- previous quantity, signed quantity change, and resulting quantity;
- required adjustment reason for manual corrections;
- timestamp and responsible user;
- optional idempotency/event key to prevent applying a retried operation twice.

Sales reduce stock, purchases increase stock, and manual adjustments use the
same movement ledger. The current product quantity is updated in the same
transaction as its movement. Lock the product row during mutation and reject
negative stock by default. Keep the movement record immutable; corrections
are new compensating movements.

### Customers, suppliers, sales, purchases, and payments

- `customers`: shop-scoped contact/profile data, optional credit limit and
  opening balance.
- `suppliers`: shop-scoped contact/profile data, optional GSTIN and opening
  balance.
- `sales` and `purchases`: shop-scoped headers with final totals, status,
  timestamp, actor, and unique invoice/reference number.
- `sale_items` and `purchase_items`: product reference plus immutable
  descriptions, SKU, unit, quantity, unit price/cost, discounts, tax rate,
  taxable amount, and line total at transaction time.
- `payments`: individual tender events with method, amount, reference,
  timestamp, and actor. Use explicit typed relations/ledgers for sale
  tenders, purchase tenders, customer repayments, and supplier payments;
  avoid a polymorphic foreign key that cannot be database-validated.
- Customer and supplier ledger entries record obligations, opening balances,
  repayments, refunds, and reversals. Compute balances from the ledger (or
  maintain a verifiable cached total); do not silently overwrite history.
- `refunds`/refund items reference the original sale/payment and record amount,
  method, reason, actor, and whether returned stock was physically restocked.

Opening-balance handling, phone uniqueness, and whether a customer can have
multiple contacts need team confirmation.

## 4. Product units, tax, discounts, and rounding

These are recommended initial rules; confirm them before sales APIs are frozen.

### Units and quantities

- Each product has one canonical base unit. Sale, purchase, and stock use that
  same unit, so totals and inventory stay comparable.
- Use integer quantities for countable units such as pieces and decimal
  quantities for weight/volume units such as kg or litres.
- Store quantities at three decimal places initially; validate increment
  precision against the product's unit.
- Do not convert between units (e.g. box to pieces) in the first release.
  Add explicit packaging/conversion factors later if the team requires them.

### GST

- The backend is the source of truth for tax calculation.
- Store a product GST percentage and snapshot it on sale/purchase line items.
- Choose whether selling prices are tax-inclusive or tax-exclusive as an
  explicit shop/invoice setting. Do not infer this from the number entered.
- MVP calculation uses one team-approved inclusive-or-exclusive policy:
  exclusive prices add the configured percentage tax to the discounted
  taxable amount; inclusive prices extract the tax component from the
  discounted gross amount without increasing that gross total.
- GST registration, place-of-supply, intra-/inter-state CGST/SGST/IGST split,
  exemptions, tax filings, and statutory invoice compliance are later scope
  until the guide/accounting requirements are confirmed. The first release
  must not claim statutory GST compliance.

### Discounts and rounding

- Initial recommendation: support line-level discount as either a validated
  amount or percentage, never both on the same line. Discount cannot exceed
  the pre-discount line amount.
- MVP supports a simple line-level discount only. Defer order-wide discounts
  and promotional rules; if later required, allocate order discounts
  proportionally before tax and preserve that allocation on the invoice.
- Use Python `Decimal`, database `NUMERIC`, and INR two-decimal currency
  rounding with `ROUND_HALF_UP`.
- Round tax and payable total per line to paise, then sum stored line totals
  for the invoice total. Store the rounded values used so invoice, payment,
  refund, and report totals reconcile.
- The Flutter client can display a server quote but must not be authoritative
  for prices, discounts, GST, totals, outstanding amounts, or stock.

## 5. API contract plan

Existing authentication, shop, category, and product routes remain in place.
New endpoints are proposals; document exact fields in OpenAPI and coordinate
them with Flutter before implementation.

### Inventory

- `GET /api/v1/inventory/stock` — paginated stock, category/search and
  low-stock filters.
- `POST /api/v1/inventory/adjustments` — product, signed delta or counted
  quantity, reason, and optional idempotency key; server returns previous,
  changed, and resulting quantity.
- `GET /api/v1/inventory/movements` — paginated movement audit with product,
  reason/source, actor, and date filters.

### Customers and suppliers

- Shop-scoped CRUD/list/search endpoints.
- Detail endpoints return profile, ledger/payment history, and outstanding.
- Repayment endpoints record partial/full customer receipts and supplier
  payments; they never accept a client-computed resulting balance.

### Sales and billing

- Draft create/update/list/detail endpoints. Drafts do not reserve or change
  stock and do not receive a final invoice number.
- `POST /api/v1/sales/{draft_id}/complete` finalizes the bill. Request contains
  product IDs, quantities, approved discount inputs, optional customer, and
  at most one `{method, amount, reference?}` tender for the MVP.
- The backend reloads prices/tax rules, recalculates totals, validates stock
  and tender amounts, records sale/items/payments/ledger/movements atomically,
  and returns the final invoice and payment status.
- Sale history/detail endpoints include line snapshots and payment history.
- Cancellation and refund endpoints create immutable reversal/refund records;
  they do not delete the original sale. Partial refunds reference returned
  lines and separately state whether goods were restocked.
- Require an idempotency key for finalization and payment/refund commands.

### Purchases and reports

- Purchase draft/complete/history/detail endpoints mirror the transactional
  protections above and increase stock only when completed.
- MVP dashboard/report endpoints provide basic daily sales and purchase
  summaries, low stock, and customer/supplier balances. Keep date-range
  filtering available where straightforward.
- Reports derive from persisted transactions and ledgers, not client-side
  aggregation of incomplete pages.

### Payment history/status

For the MVP, one payment event uses one method. A partial payment and later
repayment are separate auditable events; a sale may have an outstanding
balance. “Credit” is the unpaid amount owed, not a payment method. Derive
paid/part-paid/unpaid status from successful payments and the ledger. Refunds
are separate reversing events and expose payment history on sale,
customer, and supplier details. Defer multiple simultaneous tender methods
for one checkout (e.g. cash + UPI split tender) to a later iteration.

## 6. Flutter navigation and screen-by-screen wireframes

### Navigation flow

1. App launch checks the secure session and fetches current user/shop.
2. No valid session → onboarding (first use) → login/register.
3. Valid session → responsive authenticated shell and dashboard.
4. Phone shell uses four destinations inspired by the screenshot: **Home**,
   **Stock**, **Sales**, **More**. More contains customers, suppliers,
   purchases, reports, and settings.
5. Tablet shell uses a navigation rail/sidebar with Home, Stock, Sales,
   Customers, Purchases, Reports, and Settings visible.
6. Barcode scan from Stock opens a product; barcode scan in a draft bill adds
   the matched product or opens a clear not-found/add-product action.
7. Finalizing a draft opens a simple single-method tender entry, then a
   completed invoice/detail screen. Back navigation must not silently
   complete a transaction. Split tender is later scope.

### Wireframe descriptions

| Screen | Phone layout | Tablet adaptation |
|---|---|---|
| Onboarding | Three swipeable, skippable illustrations, short headline/body, page dots, one bottom CTA. Use the supplied shop/stock/growth art and green/yellow/coral accents. | Centered constrained-width content; same simple sequence. |
| Login | Shop mark, welcome heading, email/password fields, show-password, forgot-password if supported, primary login button, sign-up link, security reassurance. | Centered form card beside optional brand/benefit panel. |
| Registration | Name, email, password, shop name, inline validation, create-shop CTA, login link. | Two-column form only where space improves clarity; retain one clear action. |
| Dashboard | Greeting/shop status; revenue and period comparison hero; KPI grid; quick actions; sales trend; “Needs attention” low-stock list. Reference screenshots guide hierarchy, not sample values. | Persistent rail plus wider KPI row and chart/list columns. |
| Product/stock list | Search and scan actions; category chips/filter; active/low-stock filters; compact product rows with name, code/barcode, price and stock; add button. | Data-dense table/list with persistent filters and detail pane. |
| Product details | Product identity, barcode/SKU, category/brand, price/tax/unit, current/minimum stock, recent movement summary, edit/deactivate actions. | List/detail split view. |
| Add/edit product | Grouped form: identity, category/brand, SKU/barcode scanner/manual entry, unit, MRP/cost/selling price/GST, minimum level; validation near fields. | Two-column sections and fixed save/cancel footer. |
| Categories | Simple searchable category list, create/edit dialog, delete only when unused; show why deletion is blocked. | Table/list with side-panel editor. |
| Stock adjustment | Product and current quantity at top; choose add/remove or counted quantity; quantity input; required reason; preview previous/change/result; confirm. | Adjustment form beside live product summary. |
| Stock movement history | Chronological rows showing product, previous → new quantity, delta, reason/source, actor, time; filters for date/product/reason. | Filter sidebar plus sortable audit table. |
| Draft bills | Draft list with customer/name or draft label, updated time, item count, resume/delete draft action. No final invoice number. | Draft list beside selected draft preview. |
| New bill/POS | Search/scan product; cart rows with quantity controls/removal; customer or walk-in selector; server-calculated subtotal/discount/tax/total; save draft and proceed actions. | Product search/grid on left; sticky cart/totals on right. |
| Tender entry | Amount due and total; add multiple tender rows (cash/UPI/card); validate sum and remainder; record reference where applicable; confirm sale. Credit remains outstanding, not a tender. | Cart/invoice summary beside tender panel. |
| Completed invoice | Final invoice number, shop/customer, items/tax/discount/totals, payment split/status; print/share; view payment history; cancellation/refund actions based on permissions. | Printable invoice preview with actions panel. |
| Sales history/detail | Search/date/status filters; chronological invoice list; detail shows snapshots, payments, outstanding, refund/cancel history. | History table and persistent detail panel. |
| Refund/cancel | Select original lines/quantities or cancellation; reason; refund amount/method; explicit restock choice for returned items; show remaining refundable amount; confirm. | Side-by-side original bill and reversal preview. |
| Customer list/detail | Search/list, profile/contact, outstanding/credit limit, ledger and sale/payment history, record repayment action. | List with detail and ledger pane. |
| Supplier list/detail | Search/list, contact/GSTIN, outstanding, purchase/payment history, record payment action. | List/detail split view. |
| Purchase entry/history | Select supplier, add products and quantities/cost, discount/tax preview, split payment and due; completed purchases show stock movements. | Items/editor and totals/payment panel side-by-side. |
| Reports | Date range and period selector; cards/tables for sales, purchases, outstanding, product sales, low stock, tender collection. | Wider charts and report tables; export action if approved. |
| Shop/settings | Shop/contact/address/GST and invoice preferences; session/logout; staff menu only when roles are supported. | Settings navigation list and editor pane. |

### Reusable components

- Brand header/shop status, page title/subtitle, primary/secondary/destructive
  buttons, icon button, search field and filter chips.
- Validated text, password, money, quantity, date-range, and dropdown fields.
- KPI/stat card, product row/card, category chip, stock-status badge,
  transaction row, payment-method row, totals/tender summary.
- Loading skeleton, empty-state illustration/message/action, recoverable error
  panel with retry, confirmation dialog, snackbar/toast.
- Barcode scanner sheet, quantity stepper, responsive form section, audit row,
  paginated list/table, invoice preview and share/print actions.
- Shared state for network/loading/empty/error; do not duplicate response
  parsing or monetary business rules in widgets.

### Design tokens (initial proposal)

Values are approximated from the supplied screenshots and should be tuned
against implemented screens:

| Token | Proposed value |
|---|---|
| Canvas | Warm cream `#F7F7F0` |
| Surface | `#FFFEFA` |
| Primary/deep green | `#214F3E` |
| Secondary green | `#365F4E` |
| Sage | `#E5EDE2` |
| Muted yellow | `#F3E8C2` |
| Soft coral | `#F3DFD6` |
| Soft lavender | `#EEE8F2` |
| Main text | `#26352E` |
| Secondary text | `#858B83` |
| Border/divider | `#E6E5DC` |
| Spacing | 4 px base; common 8, 12, 16, 24, 32 |
| Corner radius | 12 px controls; 18–24 px cards; pill chips |
| Typography | Legible sans; 12/14 helper, 16 body, 20 section, 28–36 display |
| Touch targets | At least 48×48 logical pixels |

Use semantic success/warning/error colors and contrast-check all text; color
must not be the only signal for low stock, unpaid, or destructive actions.

## 7. Offline readiness (future work only)

The Flutter repository layer should permit a local cache without implementing
sync now.

- Offline-capable from previously synchronized data: browse products,
  categories, customer/supplier lookup, and prepare local draft carts/purchases.
- Keep offline sale/purchase drafts visibly **pending**. Do not claim a final
  invoice, payment, stock reduction, or updated balance until server acceptance.
- On future sync, send ordered operations with unique idempotency IDs. The
  server validates current prices, stock, balances, and permissions again.
- Never resolve financial or stock conflicts by last-write-wins. Stock deltas
  are events, not client replacements of an absolute quantity. Reject stale or
  insufficient-stock commands for user review; preserve the pending local
  record and server response for reconciliation.
- Use optimistic versions for concurrent master-data edits; present a
  conflict rather than silently discarding another device's changes.
- Protect cached shop data, clear it on sign-out/account switch, and test
  reconnect, retry, duplicate delivery, and conflict scenarios before enabling
  offline completion.

## 8. Feature dependencies and delivery sequence

1. **Contract and foundation:** confirm pricing/unit/payment policies, Flutter
   setup, API client, responsive shell, theme, and transaction ownership.
2. **Auth and shop shell:** connect login/register/current-user/shop APIs;
   secure session handling and unauthorized-session recovery.
3. **Catalogue:** migrate the agreed SKU/brand/MRP/GST/unit/minimum-stock
   fields; complete catalogue/category screens and barcode scanning.
4. **Inventory:** current quantity, low-stock query, stock movement ledger,
   manual adjustment audit; test concurrency and prevention of negative stock.
5. **Parties:** customers and suppliers, opening balances, credit limits,
   shop-scoped histories.
6. **Purchase flow:** purchase items/payments, supplier obligations, atomic
   stock increases.
7. **Sales flow:** persistent drafts, final checkout, tenders, stock reduction,
   customer credit, history and invoice. This depends on catalogue, inventory,
   customers, and payment contracts.
8. **Reversals and collections:** cancellations, partial/full refunds,
   customer repayments and supplier payments; append-only ledger adjustments.
9. **Dashboard/reports:** build from completed, reconciled transaction and
   ledger data.
10. **MVP release:** basic invoice output, core integration testing,
    backup/deployment documentation, Android device/tablet validation.

Offline synchronization, split tenders, advanced GST compliance, advanced
analytics, promotional/order-level discounts, unit conversion, batch/expiry
tracking, and multi-location inventory are explicitly deferred until the
essential online flows are proven and the team approves their requirements.

## 9. Testing strategy

### Backend

- Migration upgrade and model parity checks; verify constraints/indexes on
  PostgreSQL, not only SQLite.
- Authenticated and unauthenticated API tests; cross-shop read/write tests for
  every feature.
- Product validation: unique per-shop SKU/barcode, optional barcode, decimal
  fields, unit precision, category ownership, and inactive behavior.
- Inventory tests: previous/change/result values, actor/reason, idempotency,
  rollback, concurrency, negative-stock rejection, sale/purchase movement
  linkage, and immutable history.
- Sale/purchase tests: backend totals, MVP GST and discount rounding,
  single-method payment events, partial/full payment, outstanding balances,
  failed operation rollback,
  duplicate retries, cancellation and partial/full refund.
- Ledger/report tests: opening balances, repayment, supplier obligation,
  collection breakdown, date boundaries and time zones.

### Flutter

- Widget tests for field validation, loading/error/empty states, responsive
  navigation, draft/cart interactions, and refund/adjustment confirmations.
- Repository tests for token injection, 401 handling, pagination, parsing
  decimal values, retry behavior, and server validation errors.
- Integration tests for register/login, catalogue, bill completion, payments,
  stock changes, and shop isolation.
- Test representative narrow phones and landscape/tablet sizes; manually
  verify barcode camera permissions, print/share, and accessibility/touch
  targets on Android devices.

## 10. Team decisions required before implementation

Please confirm or amend these defaults:

1. SKU required or optional; whether SKU uniqueness is per shop (recommended).
2. Allowed units and fractional precision; initial recommendation is a fixed
   base unit with three decimal quantity places and no conversions.
3. Whether prices include GST; this must be explicit per shop/invoice.
4. GST jurisdiction, tax split, exemptions, and invoice compliance scope.
5. Line-level discount only for MVP (recommended), or whether order-level
   discount is also required.
6. Whether a draft snapshots prices or re-quotes current prices on checkout;
   recommendation is re-quote and require confirmation if totals changed.
7. Refund stock policy: return stock only when the operator confirms goods
   were physically returned and restockable.
8. Offline checkout remains provisional until the server confirms the sale.
9. Whether customer/supplier payments must be allocated to individual invoices
   or can initially adjust the party's aggregate ledger balance.
10. Confirm MVP payment scope: one method per payment event, with split tender
    deferred (recommended).
11. Confirm the MVP essentials versus later iterations with the project guide,
    especially basic GST rate calculations versus statutory GST compliance.

No code, database files, migrations, or Flutter project have been modified as
part of this proposal.
