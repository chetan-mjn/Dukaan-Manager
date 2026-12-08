
# Dukaan Manager — Database Design

## 1. Project Overview

Dukaan Manager is a multi-tenant shop management application
designed for local grocery and retail shops.

Multiple shops can use the same application and backend,
while each shop's business data remains isolated.

## 2. User Registration and Shop Management

- Users can register using their email or mobile number.
- A registered user can create a shop.
- The creator automatically becomes the shop owner.
- Each shop can have multiple users with different roles.
- Shop data must remain isolated from other shops.

## 3. Product Management

- Shopkeepers can add products manually.
- Products can be added using barcode scanning.
- Each shop manages its own product prices and stock.
- Products can be edited or removed.

## 4. Inventory Management

- Track available stock for each product.
- Update stock when purchases and sales occur.
- Maintain stock movement history.
- Support low-stock alerts.

## 5. Billing and Sales

- Generate bills containing multiple products.
- Calculate quantities, prices, discounts and totals.
- Maintain transaction history.
- Store the selling price at the time of each sale.

## 6. Customer and Credit Management

- Shops can maintain their own customer records.
- Customers can purchase products on credit.
- Track outstanding balances and repayments.
- Maintain customer transaction history.

## 7. Payment Management

- Support cash, UPI, card and credit payments.
- Record payment amounts and methods.
- Support partial payments where applicable.
