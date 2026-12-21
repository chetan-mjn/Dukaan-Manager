# Day 3 — API Contract Expected by Intern 4 (`TEMPORARY`)

All `Api*Repository` classes currently contain `TEMPORARY` paths and JSON keys. Flip `DukaanPartiesConfig.useMockData = false` in `frontend/lib/features/module_config.dart` once Chetan (Intern 3) confirms these contracts and Intern 1 provides the authenticated HTTP client.

## 1. Shared Conventions
- **Auth:** `Authorization: Bearer <JWT>` on every endpoint; backend must isolate records by `shop_id` from the JWT.
- **Money:** All monetary fields below are `TEMPORARY` integer paise (`int`, e.g. `20000` = `₹200.00`).
- **Error Format (Expected):** HTTP `400`/`422` validation error JSON, HTTP `401` expired/invalid token, HTTP `403`/`404` for cross-shop or missing IDs.

## 2. Endpoints & Field Confirmation Table

| Method & Path (`TEMPORARY`) | Purpose | Request Payload (`TEMPORARY`) | Response Payload (`TEMPORARY`) | Confirmed by Chetan: yes/no |
|---|---|---|---|---|
| `GET /api/v1/customers?query=&active_only=true` | List/search customers | Query params: `query`, `active_only` | List of `Customer` objects (`id`, `shop_id`, `name`, `mobile`, `address`, `customer_type`, `gstin`, `credit_limit_paise`, `opening_balance_paise`, `total_credit_given_paise`, `total_payments_received_paise`, `current_outstanding_paise`, `overdue_amount_paise`, `last_transaction_date`, `remarks`, `is_active`, `created_at`, `updated_at`) | no |
| `GET /api/v1/customers/{id}` | Get customer details & balances | Path param: `id` | Single `Customer` object | no |
| `POST /api/v1/customers` | Create customer | `name`, `mobile`, `address`, `customer_type`, `gstin`, `credit_limit_paise`, `opening_balance_paise`, `remarks`, `is_active` | Created `Customer` object | no |
| `PUT /api/v1/customers/{id}` | Edit customer | Same as create (`opening_balance_paise` lock TBD) | Updated `Customer` object | no |
| `GET /api/v1/suppliers?query=&active_only=true` | List/search suppliers | Query params: `query`, `active_only` | List of `Supplier` objects (`id`, `shop_id`, `name`, `contact_person`, `mobile`, `address`, `gstin`, `opening_balance_paise`, `total_purchases_paise`, `total_payments_made_paise`, `current_outstanding_paise`, `last_transaction_date`, `remarks`, `is_active`, `created_at`, `updated_at`) | no |
| `GET /api/v1/suppliers/{id}` | Get supplier details & balances | Path param: `id` | Single `Supplier` object | no |
| `POST /api/v1/suppliers` | Create supplier | `name`, `contact_person`, `mobile`, `address`, `gstin`, `opening_balance_paise`, `remarks`, `is_active` | Created `Supplier` object | no |
| `PUT /api/v1/suppliers/{id}` | Edit supplier | Same as create | Updated `Supplier` object | no |
| `GET /api/v1/customer-payments?customer_id=` | List customer payments | Optional query: `customer_id` | List of `CustomerPayment` (`id`, `shop_id`, `customer_id`, `customer_name`, `amount_paise`, `payment_date`, `payment_mode`, `transaction_reference`, `remarks`, `created_at`) | no |
| `POST /api/v1/customer-payments` | Record customer payment | `customer_id`, `amount_paise`, `payment_date`, `payment_mode`, `transaction_reference`, `remarks` | Created `CustomerPayment` (backend atomically updates customer outstanding & ledger) | no |
| `GET /api/v1/supplier-payments?supplier_id=` | List supplier payments | Optional query: `supplier_id` | List of `SupplierPayment` (`id`, `shop_id`, `supplier_id`, `supplier_name`, `amount_paise`, `payment_date`, `payment_mode`, `transaction_reference`, `remarks`, `created_at`) | no |
| `POST /api/v1/supplier-payments` | Record supplier payment | `supplier_id`, `amount_paise`, `payment_date`, `payment_mode`, `transaction_reference`, `remarks` | Created `SupplierPayment` (backend atomically updates supplier outstanding & ledger) | no |
| `GET /api/v1/customers/{id}/ledger` | Chronological customer ledger | Path param: `id` | List of `LedgerEntry` (`id`, `shop_id`, `party_type`, `party_id`, `entry_type`, `reference_id`, `reference_number`, `debit_paise`, `credit_paise`, `running_balance_paise`, `entry_date`, `payment_mode`, `description`, `created_at`) | no |
| `GET /api/v1/suppliers/{id}/ledger` | Chronological supplier ledger | Path param: `id` | List of `LedgerEntry` | no |
| `GET /api/v1/reports/customer-outstanding?only_positive=true` | Customer outstanding report | Query: `only_positive` | List of `Customer` sorted by outstanding desc | no |
| `GET /api/v1/reports/supplier-outstanding?only_positive=true` | Supplier outstanding report | Query: `only_positive` | List of `Supplier` sorted by outstanding desc | no |
