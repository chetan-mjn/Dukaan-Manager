import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/features/purchases/purchase_preview_screen.dart';
import 'package:frontend/models/purchase.dart';
import 'package:frontend/models/purchase_item.dart';

void main() {
  group('PurchasePreviewScreen Tests', () {
    testWidgets('displays purchase metadata, items, total, and PDF actions', (
      tester,
    ) async {
      final purchase = Purchase(
        purchaseId: 'PUR-001',
        supplierId: 'S001',
        purchaseDate: DateTime(2026, 12, 21),
        items: [
          PurchaseItem(
            productId: '1',
            productName: 'Rice',
            quantity: 3,
            purchasePrice: 45,
          ),
          PurchaseItem(
            productId: '2',
            productName: 'Sugar',
            quantity: 2,
            purchasePrice: 35,
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PurchasePreviewScreen(
            purchase: purchase,
            supplierName: 'ABC Wholesale',
          ),
        ),
      );

      expect(find.text('Supplier: ABC Wholesale'), findsOneWidget);
      expect(find.text('Purchase ID: PUR-001'), findsOneWidget);
      expect(find.text('Date: 21/12/2026'), findsOneWidget);
      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Sugar'), findsOneWidget);
      expect(find.text('\u20B9135.00'), findsOneWidget);
      expect(find.text('\u20B970.00'), findsOneWidget);
      expect(find.text('\u20B9205.00'), findsOneWidget);
      expect(find.text('Print'), findsOneWidget);
      expect(find.text('Share PDF'), findsOneWidget);
    });
  });
}
