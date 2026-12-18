
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/features/sales/invoice_preview_screen.dart';
import 'package:frontend/models/sale.dart';
import 'package:frontend/models/sale_item.dart';

Sale createPaymentTestSale() {
  return Sale(
    saleId: 'INV-PAY-001',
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
  group('Payment Edge Case Tests', () {

    testWidgets('handles partial payment correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createPaymentTestSale(),
          ),
        ),
      );

      final receivedField = find.byType(TextField).last;

      await tester.ensureVisible(receivedField);
      await tester.enterText(receivedField, '100');
      await tester.pumpAndSettle();

      // Grand total: ₹155.00
      // Received: ₹100.00
      // Balance due: ₹55.00

      final balanceRow = find.ancestor(
        of: find.text('Balance Due'),
        matching: find.byType(Row),
      ).first;

      expect(
        find.descendant(
          of: balanceRow,
          matching: find.text('₹55.00'),
        ),
        findsOneWidget,
      );

      expect(find.text('Change to Return'), findsNothing);
    });

    testWidgets('handles exact payment correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createPaymentTestSale(),
          ),
        ),
      );

      final receivedField = find.byType(TextField).last;

      await tester.ensureVisible(receivedField);
      await tester.enterText(receivedField, '155');
      await tester.pumpAndSettle();

      // Grand total: ₹155.00
      // Received: ₹155.00
      // Balance due: ₹0.00

      final balanceRow = find.ancestor(
        of: find.text('Balance Due'),
        matching: find.byType(Row),
      ).first;

      expect(
        find.descendant(
          of: balanceRow,
          matching: find.text('₹0.00'),
        ),
        findsOneWidget,
      );

      expect(find.text('Change to Return'), findsNothing);
    });

    testWidgets('handles excess payment correctly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: InvoicePreviewScreen(
            sale: createPaymentTestSale(),
          ),
        ),
      );

      final receivedField = find.byType(TextField).last;

      await tester.ensureVisible(receivedField);
      await tester.enterText(receivedField, '200');
      await tester.pumpAndSettle();

      // Grand total: ₹155.00
      // Received: ₹200.00
      // Balance due: ₹0.00
      // Change to return: ₹45.00

      final balanceRow = find.ancestor(
        of: find.text('Balance Due'),
        matching: find.byType(Row),
      ).first;

      expect(
        find.descendant(
          of: balanceRow,
          matching: find.text('₹0.00'),
        ),
        findsOneWidget,
      );

      final changeRow = find.ancestor(
        of: find.text('Change to Return'),
        matching: find.byType(Row),
      ).first;

      expect(
        find.descendant(
          of: changeRow,
          matching: find.text('₹45.00'),
        ),
        findsOneWidget,
      );
    });
  });
}
