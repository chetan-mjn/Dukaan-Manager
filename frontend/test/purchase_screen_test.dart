import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:frontend/features/purchases/purchase_screen.dart';
import 'package:frontend/services/product_api_service.dart';

MockClient createMockClient() {
  return MockClient((request) async {
    return http.Response(
      jsonEncode({
        'items': [
          {'id': 1, 'name': 'Rice', 'purchase_price': '45.00'},
          {'id': 2, 'name': 'Sugar', 'purchase_price': '35.00'},
        ],
      }),
      200,
    );
  });
}

Widget createTestApp() {
  final mockClient = createMockClient();

  return MaterialApp(
    home: PurchaseScreen(
      token: 'test-token',
      productApiService: ProductApiService(client: mockClient),
    ),
  );
}

void main() {
  group('Purchase Screen Tests', () {
    testWidgets('loads products from API', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      expect(find.text('Rice'), findsOneWidget);
      expect(find.text('Sugar'), findsOneWidget);
      expect(find.text('ADD PRODUCTS'), findsOneWidget);
    });

    testWidgets('adding the same product twice increases quantity', (
      tester,
    ) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add +').first);
      await tester.pump();

      await tester.tap(find.text('Add +').first);
      await tester.pump();

      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('quantity can be increased and decreased', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      // Add Rice.
      await tester.tap(find.text('Add +').first);
      await tester.pumpAndSettle();

      // Increase quantity.
      final addButton = find.byIcon(Icons.add_circle_outline);
      await tester.ensureVisible(addButton);
      await tester.tap(addButton);
      await tester.pumpAndSettle();

      expect(find.text('2'), findsOneWidget);

      // Decrease quantity.
      final removeButton = find.byIcon(Icons.remove_circle_outline);
      await tester.ensureVisible(removeButton);
      await tester.tap(removeButton);
      await tester.pumpAndSettle();

      expect(find.text('1'), findsWidgets);

      // Remove the product by reducing quantity to zero.
      await tester.ensureVisible(removeButton);
      await tester.tap(removeButton);
      await tester.pumpAndSettle();

      expect(find.text('No products added yet.'), findsOneWidget);
    });

    testWidgets('save purchase is disabled when cart is empty', (tester) async {
      await tester.pumpWidget(createTestApp());
      await tester.pumpAndSettle();

      final saveButton = tester.widget<ElevatedButton>(
        find.widgetWithText(ElevatedButton, 'Save Purchase'),
      );

      expect(saveButton.onPressed, isNull);
    });
  });
}
