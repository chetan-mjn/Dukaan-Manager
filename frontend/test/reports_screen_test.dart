import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/features/reports/reports_screen.dart';
import 'package:frontend/features/sales/invoice_preview_screen.dart';
import 'package:frontend/models/sale.dart';
import 'package:frontend/models/sale_item.dart';
import 'package:frontend/services/sales_repository.dart';

void main() {
  group('ReportsScreen Tests', () {
    testWidgets('shows empty state when no sales match period', (tester) async {
      final repo = SalesRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(
            token: 'test-token',
            salesRepository: repo,
            initialDate: DateTime(2026, 12, 21),
          ),
        ),
      );

      expect(find.text('\u20B90.00'), findsOneWidget);
      expect(find.text('0'), findsOneWidget);
      expect(find.text('No sales transactions found'), findsOneWidget);
      expect(find.text('Showing: 01/12/2026 – 31/12/2026'), findsOneWidget);
    });

    testWidgets('displays calculated totals and filters by period', (
      tester,
    ) async {
      final repo = SalesRepository();
      repo.addSale(
        Sale(
          saleId: 'INV-TODAY',
          saleDate: DateTime(2026, 12, 21, 11, 0),
          discount: 10,
          items: [
            SaleItem(
              productId: 'P1',
              productName: 'Rice',
              quantity: 2,
              unitPrice: 60,
            ),
          ],
        ),
      );
      repo.addSale(
        Sale(
          saleId: 'INV-EARLIER-MONTH',
          saleDate: DateTime(2026, 12, 5, 15, 30),
          items: [
            SaleItem(
              productId: 'P2',
              productName: 'Sugar',
              quantity: 3,
              unitPrice: 40,
            ),
          ],
        ),
      );
      repo.addSale(
        Sale(
          saleId: 'INV-EARLIER-YEAR',
          saleDate: DateTime(2026, 8, 12, 9, 15),
          items: [
            SaleItem(
              productId: 'P3',
              productName: 'Oil',
              quantity: 1,
              unitPrice: 200,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(
            token: 'test-token',
            salesRepository: repo,
            initialDate: DateTime(2026, 12, 21),
          ),
        ),
      );

      // Default: This Month (110 + 120 = 230, 2 transactions, 5 items sold)
      expect(find.text('\u20B9230.00'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('5 items sold'), findsOneWidget);
      expect(find.text('INV-TODAY'), findsOneWidget);
      expect(find.text('INV-EARLIER-MONTH'), findsOneWidget);
      expect(find.text('INV-EARLIER-YEAR'), findsNothing);

      // Switch to Today (110, 1 transaction, 2 items sold)
      await tester.tap(find.text('This Month'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Today').last);
      await tester.pumpAndSettle();

      expect(find.text('Showing: 21/12/2026'), findsOneWidget);
      expect(find.text('\u20B9110.00'), findsWidgets);
      expect(find.text('1'), findsOneWidget);
      expect(find.text('2 items sold'), findsOneWidget);
      expect(find.text('INV-TODAY'), findsOneWidget);
      expect(find.text('INV-EARLIER-MONTH'), findsNothing);

      // Switch to This Year (110 + 120 + 200 = 430, 3 transactions)
      await tester.tap(find.text('Today'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('This Year').last);
      await tester.pumpAndSettle();

      expect(find.text('\u20B9430.00'), findsOneWidget);
      expect(find.text('3'), findsOneWidget);
      expect(find.text('INV-EARLIER-YEAR'), findsOneWidget);
    });

    testWidgets('updates live when a new sale is added to repository', (
      tester,
    ) async {
      final repo = SalesRepository();

      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(
            token: 'test-token',
            salesRepository: repo,
            initialDate: DateTime(2026, 12, 21),
          ),
        ),
      );

      expect(find.text('No sales transactions found'), findsOneWidget);

      repo.addSale(
        Sale(
          saleId: 'INV-LIVE',
          saleDate: DateTime(2026, 12, 21, 16, 45),
          items: [
            SaleItem(
              productId: 'P1',
              productName: 'Tea',
              quantity: 1,
              unitPrice: 150,
            ),
          ],
        ),
      );
      await tester.pump();

      expect(find.text('\u20B9150.00'), findsWidgets);
      expect(find.text('INV-LIVE'), findsOneWidget);
      expect(find.text('1 item sold'), findsOneWidget);
    });

    testWidgets('tapping a transaction opens InvoicePreviewScreen', (
      tester,
    ) async {
      final repo = SalesRepository();
      repo.addSale(
        Sale(
          saleId: 'INV-OPEN-1',
          saleDate: DateTime(2026, 12, 21, 12, 0),
          items: [
            SaleItem(
              productId: 'P1',
              productName: 'Dal',
              quantity: 2,
              unitPrice: 90,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          home: ReportsScreen(
            token: 'test-token',
            salesRepository: repo,
            initialDate: DateTime(2026, 12, 21),
          ),
        ),
      );

      final card = find.text('INV-OPEN-1');
      await tester.ensureVisible(card);
      await tester.tap(card);
      await tester.pumpAndSettle();

      expect(find.byType(InvoicePreviewScreen), findsOneWidget);
      expect(find.text('Invoice Preview'), findsOneWidget);
      expect(find.text('Dal'), findsOneWidget);
    });
  });
}
