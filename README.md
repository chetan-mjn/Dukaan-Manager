# Dukaan Manager

A shop management and billing application designed for local grocery
stores and small retail businesses.

Dukaan Manager aims to simplify day-to-day shop operations by bringing
product management, barcode-based billing, inventory tracking, customer
records, credit management, payments, invoices, and business analytics
into one application.

> **Project status:** Planning / initial development\
> This project is evolving. Features and technical decisions may be
> refined as development progresses.

## Vision

Build an affordable, easy-to-use application that helps small shop
owners manage sales and inventory, keep accurate transaction records,
track customer credit, and understand their business performance.

## Planned Features

### 1. Product Management

-   Add, view, update, and delete products.
-   Store product name, barcode, category, purchase price, selling
    price, and other relevant details.
-   Search and filter products.
-   Support common product barcodes, including EAN-13 and UPC formats.
-   Import product information in bulk using CSV files.
-   Add a product manually when a scanned barcode is not found.
-   Update product prices when required.
-   Maintain price history so previous invoices retain the price charged
    at the time of sale.

### 2. Barcode Scanning and Billing

-   Scan product barcodes using a phone or tablet camera.
-   Look up scanned barcode values in the shop's product catalogue.
-   Add matched products to the billing cart.
-   Allow quantities to be adjusted in the cart.
-   Calculate subtotals, discounts, taxes (where applicable), and the
    final amount.
-   Support manual product search and selection as a fallback.
-   Generate invoices with unique invoice numbers.
-   Download, print, and share invoices or receipts.

### 3. Inventory and Stock Management

-   Track available stock for each product.
-   Automatically update stock after a completed sale.
-   Allow manual stock adjustments.
-   Notify shopkeepers when stock is low or a product is out of stock.
-   Track incoming stock and stock movement history.
-   Display current inventory quantities and estimated inventory value.

### 4. Customer Management

-   Create and manage customer profiles.
-   Store customer name and mobile number, with other details optional.
-   Keep customer registration optional for ordinary walk-in purchases.
-   Associate sales and invoices with a customer when customer details
    are provided.
-   Require an identified customer for credit transactions.
-   View each customer's purchase and payment history.

### 5. Credit Management and Payment Reminders

-   Record purchases made on credit.
-   Track outstanding balances for each customer.
-   Support full and partial repayments.
-   Set payment due dates.
-   View pending and overdue amounts.
-   Keep a history of credit entries and repayments.
-   Support payment reminders, initially through a manually initiated
    WhatsApp or SMS workflow where available.

### 6. Transaction History

-   Record every completed sale, including walk-in purchases.
-   Store transaction date and time, invoice number, items, quantities,
    unit prices, totals, and payment status.
-   Associate a transaction with a customer when applicable.
-   Keep historical sale prices unchanged when a product's current price
    is updated.
-   Search and filter transactions by date, invoice number, customer,
    and payment status.
-   Provide a chronological daily transaction view.
-   Track cancellations and refunds as separate, auditable events.

### 7. Payment Tracking

-   Support cash, UPI, debit card, credit card, bank transfer, and
    credit payments.
-   Record payment amount, method, date and time, and an optional
    payment reference.
-   Support split payments, such as part cash and part UPI for one sale.
-   Support partial payments and outstanding balances.
-   Show payment details in transaction history and invoices.

### 8. Analytics and Dashboard

-   Show sales summaries for daily, weekly, monthly, and yearly periods.
-   Identify best-selling and least-selling products.
-   Show product and category sales performance.
-   Display order counts and average order value.
-   Track revenue, estimated profit, and outstanding customer credit.
-   Show payment-method breakdowns, such as cash versus UPI.
-   Present trends and summaries using charts and reports.

> Revenue and profit are different. Profit calculations will depend on
> maintaining accurate product purchase costs and recording the relevant
> costs and adjustments.

### 9. Expense Management

-   Record and categorize shop expenses.
-   Track expenses over selected periods.
-   Compare sales revenue, estimated profit, and expenses in reports.

### 10. Authentication and Shop Management

-   Provide secure shopkeeper registration and login.
-   Keep each shop's products, customers, inventory, and transactions
    separate.
-   Consider role-based access for owners, managers, and employees.
-   Store shop profile and business details.
-   Protect application data and plan for backups.

## Planned Technology Stack

  -----------------------------------------------------------------------
  Layer                               Technology
  ----------------------------------- -----------------------------------
  Mobile and web frontend             Flutter

  Backend API                         Python with FastAPI

  Database                            PostgreSQL

  ORM                                 SQLAlchemy

  Database migrations                 Alembic

  Data validation                     Pydantic

  Authentication                      JWT-based authentication

  API communication                   REST APIs over HTTPS using JSON

  Barcode scanning                    Flutter barcode-scanning package
                                      (such as `mobile_scanner`)

  Testing                             Pytest

  Containerization                    Docker
  -----------------------------------------------------------------------

The Flutter Android and web applications will use the same FastAPI
backend and PostgreSQL database.

## High-Level Architecture

``` text
Flutter Android App ──┐
                      ├── HTTPS / REST API ── FastAPI ── PostgreSQL
Flutter Web App ──────┘
```

The Flutter applications handle the user interface and device
capabilities such as camera-based barcode scanning. FastAPI handles
authentication, validation, business rules, and database operations.
PostgreSQL stores application data.

## Development Roadmap

The implementation order may change as requirements become clearer.

1.  **Project foundation** --- repository setup, backend configuration,
    database connection, and initial Flutter structure.
2.  **Authentication and shop isolation** --- registration, login,
    authorization, and separating each shop's data.
3.  **Product catalogue** --- product CRUD, barcode lookup, CSV import,
    and price management.
4.  **Inventory** --- stock tracking, adjustments, and low-stock alerts.
5.  **Billing and sales** --- barcode scanning, cart operations,
    checkout, invoices, and transaction records.
6.  **Payments and customers** --- customer profiles, payment methods,
    split payments, credit ledger, and payment history.
7.  **Analytics and expenses** --- dashboards, sales reports, payment
    breakdowns, and expense tracking.
8.  **Testing and deployment** --- automated tests, production
    configuration, hosting, and Android build distribution.
9.  **Advanced capabilities** --- offline billing, synchronization,
    automated notifications, and other improvements.

## Future Scope

Potential improvements that may be considered after the core application
is working:

-   Offline billing with local storage and later synchronization.
-   Bluetooth or USB barcode scanner support.
-   Supplier and purchase-order management.
-   Multiple shop branches.
-   GST-compliant invoicing, subject to applicable requirements.
-   Automated WhatsApp or SMS notifications through supported providers.
-   PDF and spreadsheet report exports.
-   Advanced inventory and sales forecasting.

## Repository Structure

The exact structure will be established during implementation. A
possible starting point is:

``` text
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

-   Keep billing quick and straightforward for shopkeepers.
-   Preserve accurate historical transaction and invoice records.
-   Use database transactions for operations that update sales,
    payments, and stock together.
-   Keep each shop's data isolated and access-controlled.
-   Validate important business rules on the backend.
-   Build and test the core online workflow before implementing offline
    synchronization.
-   Expand the feature set as requirements evolve.

## Contributing and Development

This project is currently being planned and developed. Setup
instructions, contribution guidelines, environment variables, and
deployment documentation will be added as the implementation takes
shape.

## License

A license has not been selected yet. Until one is added, all rights are
reserved by the project owner.
