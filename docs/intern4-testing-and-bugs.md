# Intern 4 — Test Cases & Bug Register

## 1. Test Cases

| ID | Area | Steps | Expected Result | Verification Status |
|---|---|---|---|---|
| TC-01 | Customer Registration | Open Add Customer, enter name `Neha Desai`, mobile `9876500003`, select `Wholesale`, credit limit `3000`, opening balance `95.50`, tap Save Customer. | Customer saved with `creditLimitPaise = 300000`, `openingBalancePaise = 9550`, appears in customer list. | Automated widget test (mock) |
| TC-02 | Validation | Leave Customer Name blank, enter 5-digit mobile `12345`, invalid GSTIN `BADGSTIN`, tap Save Customer. | Inline errors shown for required name, 10-digit mobile, and 15-char GSTIN; form not submitted. | Automated widget test |
| TC-03 | Credit Sale | Record credit sale of 2L Fortune Oil (₹300) for Rajesh Shah (`openingBalance = 0`). | Rajesh `currentOutstandingPaise` becomes `30000` (₹300.00) and ledger shows `+₹300.00` debit. | Automated unit test (mock store) |
| TC-04 | Partial Payment | Record ₹100 cash payment for Neha Desai (₹195 credit) and ₹100 UPI payment for Rajesh (₹300 credit). | Neha balance becomes `₹95.00`; Rajesh balance becomes `₹200.00`; ledger running balances update. | Automated unit test (mock) |
| TC-05 | Overpayment Check | On Receive Payment for Rajesh (₹200 due), enter `250` and tap Save Payment. | Validation blocks submission with `Amount cannot exceed ₹200.00` (`allowOverpayment = false`). | Automated widget test |
| TC-06 | Customer Outstanding Report | Open Customer Outstanding Report after sample transactions. | Lists Rajesh (`₹200.00`) and Neha (`₹95.00`); excludes Amit (`₹0.00`); total shows `₹295.00`. | Automated unit test (mock) |
| TC-07 | Supplier Outstanding | Record 50 x ₹20 = ₹1,000 purchase unpaid, pay ₹400, then pay ₹600. | Supplier outstanding goes `₹1,000.00` -> `₹600.00` -> `₹0.00`; ledger records 3 entries. | Automated unit test (mock) |
| TC-08 | Empty States | Open Customer List and Supplier List when repository returns `[]`. | Displays `No customers yet` / `No suppliers yet` with Add action button. | Automated widget test |
| TC-09 | No-Network State | Open Customer List and Supplier List when repository throws `SocketException`. | Displays offline icon, network error message, and `Retry` button. | Automated widget test |
| TC-10 | Invalid / Expired Token | Call protected `/api/v1/customers` or `/api/v1/customer-payments` with expired/invalid JWT. | Backend returns HTTP 401; app clears session/prompts re-login. | **Not tested** (API stubs only; pending Intern 1 & Intern 3) |
| TC-11 | Shop Isolation | Authenticate as Shop A user and request Shop B customer/supplier ID. | Backend returns HTTP 403/404; Shop A never sees Shop B records. | **Not tested** (pending Intern 3 backend + PostgreSQL) |

## 2. Acceptance Tests Status

- **Add customer saved:** Passed on mock repository (`customer_form_screen_test.dart`, `module_states_and_scenario_test.dart`).
- **Add supplier saved:** Passed on mock repository (`supplier_form_screen_test.dart`, `module_states_and_scenario_test.dart`).
- **Credit sale increases customer outstanding:** Passed on mock store (`customer_balance_test.dart`, `module_states_and_scenario_test.dart`).
- **Payment reduces outstanding correctly:** Passed on mock repository for both customers and suppliers (`customer_balance_test.dart`, `supplier_balance_test.dart`).
- **Customer ledger shows transactions correctly:** Passed on mock repository (`customer_balance_test.dart`).

## 3. Bug Register

| Bug # | Module | Description | Steps to Reproduce | Expected | Actual | Severity | Status |
|---|---|---|---|---|---|---|---|
| BUG-01 | Customer / Supplier Forms | `ListView` unmounted off-screen `TextFormField`s, causing `Form.validate()` and widget tests to miss top-field errors when scrolled down. | Scroll to Save button on `CustomerFormScreen` and submit empty form. | All fields remain in `Form` tree and validate. | Top fields unmounted when scrolled off-screen. | High | **Fixed** (switched to `SingleChildScrollView` + `Column`) |
| BUG-02 | Outstanding Reports | Date-range filter end boundary used `23:59:59` instead of `< nextDayStart`, potentially excluding timestamps with milliseconds on the end date. | Filter report to a date range where `lastTransactionDate` is `23:59:59.500` on end date. | Include all transactions on the end date. | Excluded timestamps after `23:59:59.000`. | Low | **Fixed** (changed to `isBefore(endExclusive)`) |
| BUG-03 | Frontend Shell / Runner | `flutter run` failed initially because `frontend/` had no `lib/main.dart` or platform runner folders. | Run `flutter run` in `frontend/`. | App launches on Windows/Android/Web. | Missing entry point and platform directories. | High | **Fixed** (added temporary `main.dart` & generated runners) |
| BUG-04 | API / Auth Integration | `ApiCustomerRepository`, `ApiSupplierRepository`, `ApiPaymentRepository`, and `ApiLedgerRepository` throw `UnimplementedError` when `useMockData = false`. | Set `DukaanPartiesConfig.useMockData = false` and open any screen. | Calls Intern 3 REST endpoints with JWT. | Throws `UnimplementedError`. | High | **Open** (blocked on Intern 3 API contract & Intern 1 HTTP client) |
| BUG-05 | Material Import | `flutter analyze` reports 23 `deprecated_member_use` `info` notices for `package:flutter/material.dart` on Flutter 3.47+. | Run `flutter analyze` in `frontend/`. | Zero analyzer issues. | 23 info notices (`material_ui` migration). | Low | **Open** (awaiting Intern 1 decision on target package) |
