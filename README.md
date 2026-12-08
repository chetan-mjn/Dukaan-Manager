# Dukaan Manager

A shop management and billing application designed for local grocery stores and small retail businesses.

Dukaan Manager aims to simplify day-to-day shop operations by bringing product management, barcode-based billing, inventory tracking, customer and supplier records, credit management, purchase management, payments, invoices, and business analytics into one application.

> **Project status:** Planning / Initial Development  
> Features and technical decisions may be refined as development progresses.

## Vision

Build an affordable, easy-to-use application that helps small shop owners manage sales and inventory, maintain accurate transaction records, track customer and supplier balances, and understand their business performance.

## Planned Features

### 1. Product Management

- Add, view, update, and delete products.
- Store product name, barcode, category, purchase price, selling price, and other relevant details.
- Search and filter products.
- Support common product barcodes, including EAN-13 and UPC formats.
- Import product information in bulk using CSV files.
- Add products manually when a scanned barcode is not found.
- Update product prices when required.
- Maintain price history so previous invoices retain the price charged at the time of sale.

### 2. Barcode Scanning and Billing

- Scan product barcodes using a phone or tablet camera.
- Look up scanned barcode values in the shop's product catalogue.
- Add matched products to the billing cart.
- Allow quantities to be adjusted in the cart.
- Calculate subtotals, discounts, applicable taxes, and the final amount.
- Support manual product search and selection as a fallback.
- Generate invoices with unique invoice numbers.
- Generate PDF bills containing shop details, customer details, bill number, date, products, quantities, rates, discounts, applicable taxes, total amount, amount received, and balance due.
- Share generated bills using the Android sharing facility.
- Support invoice download and printing where available.

### 3. Inventory and Stock Management

- Track available stock for each product.
- Automatically reduce stock after a completed sale.
- Automatically increase stock after a successfully recorded purchase.
- Allow manual stock adjustments.
- Notify shopkeepers when stock is low or a product is out of stock.
- Track incoming stock and stock movement history.
- Display current inventory quantities and estimated inventory value.

### 4. Customer Management

- Create, view, update, and search customer profiles.
- Store customer name, mobile number, address, customer type, and other relevant details.
- Support retail and wholesale customer types.
- Keep customer registration optional for ordinary walk-in purchases.
- Associate sales and invoices with customers when details are provided.
- Require an identified customer for credit transactions.
- View customer purchase and payment history.
- Display customer outstanding balances.

### 5. Credit Management (Udhar)

- Record credit sales.
- Track outstanding balances for each customer.
- Support full and partial repayments.
- Record payment date, amount, payment mode, and optional transaction reference.
- View pending and overdue amounts.
- Track credit-limit utilisation.
- Maintain a customer ledger containing credit entries and repayments.
- Display total credit given, total payments received, and current outstanding balance.
- Support manually initiated WhatsApp or SMS payment reminders where available.

### 6. Supplier Management

- Add, view, update, and search supplier records.
- Store supplier name, contact person, mobile number, address, optional GSTIN, opening balance, and remarks.
- View supplier details and transaction history.
- Track supplier outstanding balances.
- Maintain a supplier ledger to record purchases and payments.

### 7. Purchase Management

- Create and view purchase records.
- Select an existing supplier.
- Select products and enter purchase quantities.
- Record purchase price, discount, and applicable taxes.
- Calculate the total purchase amount.
- Record the amount paid and outstanding supplier amount.
- Maintain purchase history.
- Automatically increase available stock after a successfully recorded purchase.
- Associate purchase transactions with the relevant supplier.

### 8. Payment Tracking

- Support cash, UPI, debit card, credit card, bank transfer, and other payment modes.
- Record payment amount, method, date and time, and optional transaction reference.
- Support full and partial payments.
- Support split payments, such as part cash and part UPI for one sale.
- Record customer payments against outstanding credit.
- Record supplier payments against outstanding supplier balances.
- Maintain customer and supplier payment histories.
- Display payment details in transaction history and invoices.

### 9. Transaction History

- Record every completed sale, including walk-in purchases.
- Store transaction date and time, invoice number, items, quantities, unit prices, totals, and payment status.
- Associate transactions with customers or suppliers where applicable.
- Preserve historical sale prices when current product prices are updated.
- Search and filter transactions by date, invoice number, customer, supplier, and payment status.
- Provide chronological transaction views.
- Track cancellations and refunds as separate, auditable events.

### 10. Analytics, Dashboard and Reports

Provide a dashboard with useful summaries of shop activity.

**Required reports:**

- Daily sales report.
- Monthly sales report.
- Purchase report.
- Customer outstanding report.
- Supplier outstanding report.
- Product-wise sales report.
- Low-stock products report.
- Payment-mode-wise collection report.

**Additional dashboard insights:**

- Weekly and yearly sales summaries.
- Best-selling and least-selling products.
- Product and category sales performance.
- Order counts and average order value.
- Revenue, estimated profit, and outstanding customer credit.
- Payment-method breakdowns.
- Visual trends and summaries using charts.

Reports should support date-range selection.

> Revenue and profit are different. Profit calculations depend on accurate product purchase costs and the relevant costs and adjustments being recorded.

### 11. Expense Management

- Record and categorize shop expenses.
- Track expenses over selected periods.
- Compare sales revenue, estimated profit, and expenses in reports.

### 12. Authentication and Shop Management

- Provide secure shopkeeper registration and login.
- Store shop profile and business details.
- Keep each shop's products, customers, suppliers, inventory, and transactions separate.
- Consider role-based access for owners, managers, and employees.
- Protect application data and plan for database backups.

### 13. Testing and Bug Tracking

Test important workflows to ensure financial accuracy, reliable stock updates, and correct transaction records.

**Planned test cases:**

- Product registration.
- Customer registration.
- Sales entry.
- Credit sales.
- Full and partial payments.
- Stock reduction after sales.
- Purchase entry.
- Stock increase after purchases.
- Customer outstanding balance calculations.
- Supplier outstanding balance calculations.
- PDF bill generation.
- Daily and monthly reports.

**Bug Register**

Maintain a bug register containing:

- Bug number.
- Module.
- Description.
- Steps to reproduce.
- Expected result.
- Actual result.
- Severity.
- Assigned developer.
- Status.

## Technology Stack

| Layer | Technology |
|---|---|
| Mobile and web frontend | Flutter |
| Backend API | Python with FastAPI |
| Database | PostgreSQL |
| ORM | SQLAlchemy |
| Database migrations | Alembic |
| Data validation | Pydantic |
| Authentication | JWT-based authentication |
| API communication | REST APIs over HTTPS using JSON |
| Barcode scanning | Flutter barcode-scanning package (such as `mobile_scanner`) |
| Testing | Pytest |
| Containerization | Docker |

The backend framework is Python with FastAPI, approved for this project in place of the Java Spring Boot framework originally mentioned in the assignment.

## High-Level Architecture

```text
Flutter Android App ──┐
                      ├── HTTPS / REST API ── FastAPI ── PostgreSQL
Flutter Web App ──────┘
```

The Flutter applications handle the user interface and device capabilities such as camera-based barcode scanning. FastAPI handles authentication, validation, business rules, and database operations. PostgreSQL stores application data.

## Development Roadmap

1. **Project Foundation** — Repository setup, backend configuration, database connection, and initial Flutter structure.
2. **Authentication and Shop Isolation** — Registration, login, authorization, shop profile, and separating each shop's data.
3. **Product Catalogue** — Product CRUD, barcode lookup, CSV import, and price management.
4. **Inventory Management** — Stock tracking, manual adjustments, low-stock alerts, and stock movement history.
5. **Customer and Supplier Management** — Customer records, supplier records, customer ledger, and supplier ledger.
6. **Billing and Sales** — Barcode scanning, cart operations, checkout, invoices, PDF generation, and transaction records.
7. **Purchase Management** — Purchase entries, supplier selection, purchase history, supplier outstanding, and automatic stock updates.
8. **Payments and Credit** — Customer credit, full and partial payments, supplier payments, payment modes, and outstanding balances.
9. **Dashboard and Reports** — Daily and monthly sales, purchase reports, outstanding reports, product-wise sales, low-stock reports, and payment collections.
10. **Testing and Deployment** — Automated tests, bug tracking, production configuration, database backup, documentation, and Android build distribution.

## Future Scope

Potential improvements that may be considered after the core application is working:

- Offline billing with local storage and later synchronization.
- Bluetooth or USB barcode scanner support.
- Multiple shop branches.
- Advanced GST-compliant invoicing, subject to applicable requirements.
- Automated WhatsApp or SMS notifications through supported providers.
- PDF and spreadsheet report exports.
- Advanced inventory and sales forecasting.
- More detailed employee roles and permissions.
- Advanced analytics and business insights.

## Repository Structure

The exact structure will be established during implementation. A possible starting point is:

```text
dukaan-manager/
├── backend/
│   ├── app/
│   ├── tests/
│   ├── alembic/
│   └── requirements.txt
├── frontend/
│   └── (Flutter application)
├── docs/
├── .gitignore
└── README.md
```

## Project Principles

- Keep billing quick and straightforward for shopkeepers.
- Preserve accurate historical transaction and invoice records.
- Use database transactions for operations that update sales, payments, and stock together.
- Keep each shop's data isolated and access-controlled.
- Validate important business rules on the backend.
- Never store passwords in plain text.
- Never expose database credentials in the Flutter application.
- Maintain accurate customer and supplier outstanding balances.
- Test important financial and inventory operations.
- Build and test the core online workflow before implementing offline synchronization.

## Project Deliverables

- Complete Flutter source code.
- Complete FastAPI backend source code.
- Android APK.
- PostgreSQL database schema and ER diagram.
- Database backup and backup instructions.
- API documentation.
- Postman collection.
- Test cases.
- Bug register.
- User manual.
- Installation instructions.
- Final project presentation.

## Contributing and Development

This project is currently being planned and developed. Setup instructions, contribution guidelines, environment variables, and deployment documentation will be added as implementation progresses.

## License

A license has not been selected yet. Until one is added, all rights are reserved by the project owner.