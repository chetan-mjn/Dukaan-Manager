# Day 1 — Requirements & Business Rules (Intern 4 Module)

## 1. Customer Fields & Validation
Defined in `Customer` (`frontend/lib/features/customers/models/customer.dart`) and validated in `CustomerFormScreen` (`frontend/lib/features/customers/screens/customer_form_screen.dart`):

| Field | Required / Optional | Validation / Rule |
|---|---|---|
| `name` | Required | Non-empty trimmed string (`Enter customer name`). |
| `mobile` | Required | Digits only, exact 10-digit regex `^\d{10}$`. |
| `customerType` | Required (default `retail`) | `Retail` (`retail`) or `Wholesale` (`wholesale`). |
| `address` | Optional | Multi-line text; `null` if blank. |
| `gstin` | Optional | Uppercased; if non-empty, must match `^\d{2}[A-Z]{5}\d{4}[A-Z]{1}[1-9A-Z]{1}Z[0-9A-Z]{1}$` (15 chars). |
| `creditLimitPaise` | Optional (default `0`) | Numeric INR via `AmountInput`, max 2 decimals, `>= 0`. |
| `openingBalancePaise` | Optional (default `0`) | Numeric INR via `AmountInput`, max 2 decimals, `>= 0`; disabled when editing (`TEMPORARY`). |
| `remarks` | Optional | Multi-line text; `null` if blank. |

## 2. Supplier Fields & Validation
Defined in `Supplier` (`frontend/lib/features/suppliers/models/supplier.dart`) and validated in `SupplierFormScreen` (`frontend/lib/features/suppliers/screens/supplier_form_screen.dart`):

| Field | Required / Optional | Validation / Rule |
|---|---|---|
| `name` | Required | Non-empty trimmed string (`Enter supplier name`). |
| `contactPerson` | Optional | Text; `null` if blank. |
| `mobile` | Required | Digits only, exact 10-digit regex `^\d{10}$`. |
| `address` | Optional | Multi-line text; `null` if blank. |
| `gstin` | Optional | Uppercased; if non-empty, must match 15-character GSTIN regex. |
| `openingBalancePaise` | Optional (default `0`) | Numeric INR via `AmountInput`, max 2 decimals, `>= 0`; disabled when editing (`TEMPORARY`). |
| `remarks` | Optional | Multi-line text; `null` if blank. |

## 3. Credit (Udhar) & Payment Workflow
- **Walk-in vs Credit Customers:** `CustomerPicker(allowWalkIn: true)` allows cash sales without a customer account; credit sales and payments require an identified customer (`allowWalkIn: false`).
- **Credit Sale / Purchase Impact:** Unpaid or partial credit sales increase `currentOutstandingPaise` and add a `credit_sale` debit entry in `LedgerEntry`. Unpaid or partial supplier purchases increase supplier `currentOutstandingPaise` and add a `purchase` debit entry.
- **Payment Recording:** `CustomerPaymentScreen` and `SupplierPaymentScreen` record a payment transaction (`CustomerPayment` / `SupplierPayment`) via `PaymentRepository`, then re-fetch the authoritative party balance from `CustomerRepository.getCustomerById` / `SupplierRepository.getSupplierById`.
- **Supported Payment Modes (`PaymentMode`):** `Cash` (`cash`), `UPI` (`upi`), `Card` (`card`), `Bank Transfer` (`bank_transfer`), `Other` (`other`).
- **Partial & Full Payments:** Supported on both customer and supplier payment screens (`Pay Full` shortcut prefills `currentOutstandingPaise`).
- **Auditability:** Financial entries have no delete action in `CustomerLedgerScreen` or `SupplierLedgerScreen`.

## 4. Outstanding Balance & Money Rules
- **Decimal-Safe INR:** All monetary amounts use integer paise (`int`) via `Money` (`frontend/lib/features/shared/utils/money.dart`); zero `double` values are used.
- **Customer Metrics Displayed:** `totalCreditGivenPaise`, `totalPaymentsReceivedPaise`, `currentOutstandingPaise`, `lastTransactionDate`, `overdueAmountPaise`, and credit-limit utilisation (`(outstanding * 100) ~/ limit`).
- **Supplier Metrics Displayed:** `totalPurchasesPaise`, `totalPaymentsMadePaise`, `currentOutstandingPaise`, and `lastTransactionDate`.

## 5. Open Rules Still Needing Team / Mentor Approval
| Rule | Current Module Behaviour (`TEMPORARY`) | Decision Needed |
|---|---|---|
| **Overpayment** | `allowOverpayment = false` (blocks payments `> currentOutstandingPaise` and blocks payment when due is `0`). | Reject overpayment vs allow advance (negative) balance? |
| **Overdue Threshold** | Reads `overdueAmountPaise` from backend/model; UI flags `overdueAmountPaise > 0`. | Number of days (e.g. 15/30 days) or per-invoice due date? |
| **Credit-Limit Exceeded** | `CustomerDetailScreen` & `CustomerCreditOverviewScreen` turn utilisation bar red at `>= 100%`. | Warn and allow vs hard-block credit sale in Intern 5's checkout? |
| **Deactivation / Deletion** | `isActive` exists on `Customer` and `Supplier` models; no delete/deactivate button in UI yet. | Block hard delete when history exists and expose soft-deactivate (`isActive = false`)? |
| **Opening Balance Edit** | Disabled when editing an existing customer/supplier (`enabled: !widget.isEditing`). | Keep locked after creation or allow adjustment? |
