import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/features/sales/invoice_preview_screen.dart';
import 'package:frontend/models/sale.dart';
import 'package:frontend/models/sale_item.dart';

Sale createSampleSale() {
  return Sale(
    saleId: 'INV-001',
    saleDate: DateTime(2026, 12, 17),
    discount: 10,
    items: [
      SaleItem(
        productId: 'P001',
        productName: 'Rice',
        quantity: 2,
        unitPrice: 60,
      ),
      SaleItem(
        productId: 'P002',
        productName: 'Sugar',
        quantity: 1,
        unitPrice: 45,
      ),
    ],
  );
}

void main() {
  group('Invoice Preview Tests', () {
    testWidgets('calculates subtotal and discount correctly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createSampleSale(),
          ),
        ),
      );

      expect(find.text('₹165.00'), findsOneWidget);
      expect(find.text('- ₹10.00'), findsOneWidget);
      expect(find.text('₹155.00'), findsWidgets);
    });

    testWidgets('calculates tax and balance due correctly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createSampleSale(),
          ),
        ),
      );

      // Illustrative test rate, not an approved GST rate.
      final taxField = find.byType(TextField).at(0);

      await tester.ensureVisible(taxField);
      await tester.pumpAndSettle();
      await tester.enterText(taxField, '5');
      await tester.pumpAndSettle();

      expect(find.text('₹7.75'), findsOneWidget);
      expect(find.text('₹162.75'), findsNWidgets(2));

      final receivedField = find.byType(TextField).at(1);

      await tester.ensureVisible(receivedField);
      await tester.pumpAndSettle();
      await tester.enterText(receivedField, '160');
      await tester.pumpAndSettle();

      expect(find.text('₹2.75'), findsOneWidget);
    });

    testWidgets('rounds invoice amounts to two decimal places',
        (tester) async {
      final sale = Sale(
        saleId: 'INV-002',
        saleDate: DateTime(2026, 12, 17),
        items: [
          SaleItem(
            productId: 'P003',
            productName: 'Test Product',
            quantity: 1,
            unitPrice: 1.125,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(sale: sale),
        ),
      );

      expect(find.text('₹1.13'), findsWidgets);
    });
  });
    group('Invoice Details Tests', () {
    testWidgets('displays invoice reference and date correctly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createSampleSale(),
          ),
        ),
      );

      expect(find.text('INV-001'), findsOneWidget);
      expect(find.text('17/12/2026'), findsOneWidget);
    });

    testWidgets('displays shop and customer details correctly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createSampleSale(),
            shopName: 'My Grocery Store',
            shopAddress: 'Vadodara, Gujarat',
            shopPhone: '9876543210',
            customerName: 'Test Customer',
          ),
        ),
      );

      expect(find.text('My Grocery Store'), findsOneWidget);
      expect(find.text('Vadodara, Gujarat'), findsOneWidget);
      expect(find.text('9876543210'), findsOneWidget);
      expect(find.text('Test Customer'), findsOneWidget);
    });

    testWidgets('displays all purchased products correctly',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createSampleSale(),
          ),
        ),
      );

      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Sugar'), findsOneWidget);
    });
  });
}