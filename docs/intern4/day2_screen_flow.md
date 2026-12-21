# Day 2 — Screen Flows & Text Wireframes (Intern 4 Module)

## 1. Navigation Map
```text
Intern4HomeScreen (temporary launcher in main.dart)
 ├── Customers -> CustomerListScreen
 │    ├── [+ Add Customer] -> CustomerFormScreen (Add)
 │    └── [Tap Customer]   -> CustomerDetailScreen
 │         ├── [Edit Icon]               -> CustomerFormScreen (Edit)
 │         ├── [Receive Payment]         -> CustomerPaymentScreen
 │         └── [View Transaction History]-> CustomerLedgerScreen
 │              └── [Receive Payment]    -> CustomerPaymentScreen
 ├── Receive Customer Payment -> CustomerPaymentScreen (uses CustomerPicker)
 ├── Customer Credit & Overdue -> CustomerCreditOverviewScreen -> CustomerDetailScreen
 ├── Suppliers -> SupplierListScreen
 │    ├── [+ Add Supplier] -> SupplierFormScreen (Add)
 │    └── [Tap Supplier]   -> SupplierDetailScreen
 │         ├── [Edit Icon]               -> SupplierFormScreen (Edit)
 │         ├── [Make Payment]            -> SupplierPaymentScreen
 │         └── [View Transaction History]-> SupplierLedgerScreen
 │              └── [Make Payment]       -> SupplierPaymentScreen
 ├── Make Supplier Payment -> SupplierPaymentScreen (uses SupplierPicker)
 ├── Customer Outstanding Report -> CustomerOutstandingReportScreen -> CustomerDetailScreen
 └── Supplier Outstanding Report -> SupplierOutstandingReportScreen -> SupplierDetailScreen
```

## 2. Screen Wireframes & States

### `CustomerListScreen` / `SupplierListScreen`
```text
+------------------------------------------+
| Customers / Suppliers                    |
+------------------------------------------+
| [Search by name / contact / mobile   (x)]|
+------------------------------------------+
| Name                     [Due/Settled]   |
| 9876500002 • Retail                      |
|------------------------------------------|
| ...                                      |
|                        [+ Add Customer]  |
+------------------------------------------+
States: Loading (spinner), Empty (EmptyStateView + Add CTA when no search),
        Error / No-Network (ErrorStateView + Retry), Pull-to-refresh.
```

### `CustomerFormScreen` / `SupplierFormScreen`
```text
+------------------------------------------+
| Add / Edit Customer (or Supplier)        |
+------------------------------------------+
| [ Name *                                ]|
| [ Contact Person (Supplier only)        ]|
| [ Mobile Number * (10 digits)           ]|
| [ Retail ] [ Wholesale ] (Customer only) |
| [ Address (Optional)                    ]|
| [ GSTIN (Optional, 15 chars)            ]|
| [ Credit Limit (Customer only, ₹)       ]|
| [ Opening Balance (₹, locked on edit)   ]|
| [ Remarks (Optional)                    ]|
| [           Save Changes / Save         ]|
+------------------------------------------+
States: Inline field validation, Saving spinner on button, SnackBar on failure.
```

### `CustomerDetailScreen` / `SupplierDetailScreen`
```text
+------------------------------------------+
| Name                              [Edit] |
+------------------------------------------+
| Name / Mobile / Type      [Due ₹200.00]  |
| Address / GSTIN / Remarks (if present)   |
+------------------------------------------+
| Total Credit / Purchases     ₹300.00     |
| Total Received / Paid        ₹100.00     |
| Current Outstanding          ₹200.00     |
| Last Transaction Date        07/12/2026  |
+------------------------------------------+
| Credit-Limit Utilisation (Customer) 20%  |
| [====----------------] ₹200 / ₹10,000    |
+------------------------------------------+
| [ Receive Payment / Make Payment       ] |
| [ View Transaction History             ] |
+------------------------------------------+
States: Loading, Error / No-Network + Retry, Pull-to-refresh.
```

### `CustomerPaymentScreen` / `SupplierPaymentScreen`
```text
+------------------------------------------+
| Receive Customer / Make Supplier Payment |
+------------------------------------------+
| [ CustomerPicker / SupplierPicker      v]|
| Current Outstanding: [Due ₹200.00] [Pay Full]
| [ Payment Amount * (₹)                  ]|
| [ Payment Date (dd/MM/yyyy)         [cal]]
| Payment Mode:                            |
| [Cash] [UPI] [Card] [Bank Transfer] [Other]
| [ Transaction Reference (Optional)      ]|
| [ Remarks (Optional)                    ]|
| [             Save Payment              ]|
+------------------------------------------+
```

### `CustomerLedgerScreen` / `SupplierLedgerScreen`
```text
+------------------------------------------+
| <Party Name> Ledger                      |
+------------------------------------------+
| Current Outstanding: ₹200.00   [Due ...] |
| (Supplier: Purchases / Paid + [All|Pay]) |
+------------------------------------------+
| (+) Credit Sale / Purchase    +₹300.00   |
|     06/12/2026 • INV-1002     Bal: ₹300  |
| (-) Payment Received / Made   -₹100.00   |
|     07/12/2026 • Cash         Bal: ₹200  |
|                       [+ Receive/Make Pay]
+------------------------------------------+
States: Loading, Empty, Error / No-Network + Retry, Pull-to-refresh.
        No delete button on any entry.
```

### `CustomerCreditOverviewScreen` & Outstanding Reports
- **Credit & Overdue:** Filter chips (`All Outstanding` / `Overdue Only`), cards with `OutstandingBadge` + utilisation bar.
- **Customer / Supplier Outstanding Reports:** Date-range chip (`All Dates` / `showDateRangePicker` + `Clear`), summary banner (party count + total INR), sorted party list.

## 3. Edge Cases Handled
- Empty search results vs truly empty list (hides `Add` button when search text is active).
- Off-screen validation in forms (`SingleChildScrollView` keeps all fields mounted in `Form`).
- End-of-day timestamps in report date-range filtering (`isBefore(endExclusive)`).
- Blocking overpayment or zero-outstanding payment when `allowOverpayment == false`.
- `SocketException` / network string detection showing offline icon + retry.
