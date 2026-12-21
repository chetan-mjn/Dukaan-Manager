# Dukaan Manager — Intern 4 Module Documentation
*(Customers, Credit / Udhar, Suppliers, Payments & Ledgers)*

## 1. Purpose
This module lets small retail shopkeepers manage customer profiles, track customer credit (udhar) and repayments, manage supplier profiles and purchase dues, view chronological party ledgers, and check outstanding balance reports in INR.

## 2. How It Works
- **Architecture:** UI screens talk only to abstract repository interfaces (`CustomerRepository`, `SupplierRepository`, `PaymentRepository`, `LedgerRepository`).
- **Mock vs Live API Switch:** `DukaanPartiesConfig.useMockData` in `frontend/lib/features/module_config.dart` switches between `Mock*Repository` (backed by `MockPartiesStore.instance`) and `Api*Repository` stubs.
- **Decimal-Safe Money (`Money`):** All monetary values are stored and calculated as integer paise (`int`, e.g. `₹200.00` = `20000` paise) using `Money` in `frontend/lib/features/shared/utils/money.dart`. No floating-point (`double`) arithmetic is used.
- **Authoritative Balances:** Payment screens record a transaction (`CustomerPayment` / `SupplierPayment`) via `PaymentRepository` and then re-fetch the party's updated balance from the repository instead of editing balances locally.
- **Auditability:** Financial ledger entries have no delete action in the UI.

## 3. Database Tables Used (TEMPORARY — Pending Intern 3 Confirmation)
Exact column names and types are owned by Intern 3. The module expects data corresponding to:
- `customers`: `id`, `shop_id`, `name`, `mobile`, `address`, `customer_type` (`retail`/`wholesale`), `gstin`, `credit_limit_paise`, `opening_balance_paise`, `total_credit_given_paise`, `total_payments_received_paise`, `current_outstanding_paise`, `overdue_amount_paise`, `last_transaction_date`, `remarks`, `is_active`.
- `suppliers`: `id`, `shop_id`, `name`, `contact_person`, `mobile`, `address`, `gstin`, `opening_balance_paise`, `total_purchases_paise`, `total_payments_made_paise`, `current_outstanding_paise`, `last_transaction_date`, `remarks`, `is_active`.
- `customer_payments`: `id`, `shop_id`, `customer_id`, `amount_paise`, `payment_date`, `payment_mode`, `transaction_reference`, `remarks`, `created_at`.
- `supplier_payments`: `id`, `shop_id`, `supplier_id`, `amount_paise`, `payment_date`, `payment_mode`, `transaction_reference`, `remarks`, `created_at`.
- **Sales & Purchase Data Read:** Chronological ledger views read credit sale entries (`credit_sale` from Intern 5's sales) and purchase entries (`purchase` from Intern 5's purchases) alongside payment entries via `LedgerEntry`.

## 4. APIs Called (TEMPORARY Endpoints — Pending Intern 3)
- Customers: `GET /api/v1/customers`, `GET /api/v1/customers/{id}`, `POST /api/v1/customers`, `PUT /api/v1/customers/{id}`
- Suppliers: `GET /api/v1/suppliers`, `GET /api/v1/suppliers/{id}`, `POST /api/v1/suppliers`, `PUT /api/v1/suppliers/{id}`
- Payments: `GET /api/v1/customer-payments`, `POST /api/v1/customer-payments`, `GET /api/v1/supplier-payments`, `POST /api/v1/supplier-payments`
- Ledgers & Reports: `GET /api/v1/customers/{id}/ledger`, `GET /api/v1/suppliers/{id}/ledger`, `GET /api/v1/reports/customer-outstanding`, `GET /api/v1/reports/supplier-outstanding`

## 5. Error Handling
- **Screen States:** All list, detail, ledger, overdue, and report screens render loading spinners, `EmptyStateView`, and `ErrorStateView` (with a `Retry` button and offline icon when a `SocketException` / network error is detected).
- **Form Validation:** Required fields, 10-digit mobile numbers, optional 15-character GSTIN format, and 2-decimal INR amounts (`AmountInput`) are validated before submission.
- **Overpayment Protection:** `CustomerPaymentScreen` and `SupplierPaymentScreen` default `allowOverpayment = false`, blocking payments above current outstanding until the team confirms advance-balance rules.
- **Submission Failures:** Caught exceptions during save display a `SnackBar` without losing form input.

## 6. Interaction with Other Modules
- **Intern 1 (App Shell & Auth):** Will provide the main app navigation, shared theme, authenticated HTTP client, and JWT expired-token handling.
- **Intern 3 (Backend & DB):** Owns FastAPI endpoints, PostgreSQL schema, JWT shop isolation, and atomic balance/ledger updates.
- **Intern 5 (Sales, Purchases & Reports):** Can embed `CustomerPicker(allowWalkIn: true/false)` in New Sale and `SupplierPicker` in New Purchase; credit sales and unpaid purchases feed into the customer/supplier ledgers and outstanding totals.

## 7. How It Was Tested
- **Unit & Widget Tests (`flutter test`):** 15 automated tests across 6 files covering `Money` INR parsing/formatting, Customer & Supplier form validations, empty and no-network screen states, overpayment blocking, ABC General Stores 5-transaction scenario (Amit `0`, Rajesh `300 -> 200`, Neha `95`), and supplier purchase/payment balances (`1000 -> 600 -> 0`).
- **Static Analysis & Build:** `flutter analyze` (0 errors, 0 warnings; 24 `material_ui` deprecation info notices) and `flutter build windows --debug` succeeded.
- **Scope Note:** All data-layer tests ran against `MockPartiesStore`; live API, JWT expiry, and multi-shop backend isolation remain untested until Intern 3's backend is connected.
