
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/features/sales/sales_screen.dart';

void main() {
  group('Sales Cart Edge Case Tests', () {
    testWidgets('adding an existing product increases quantity',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SalesScreen()),
      );

      final searchField = find.byType(TextField).first;

      await tester.enterText(searchField, 'Rice');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Add +'));
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);
    });

    testWidgets('quantity can be increased and decreased',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SalesScreen()),
      );

      await tester.tap(
        find.byIcon(Icons.add_circle_outline).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('3'), findsOneWidget);

      await tester.tap(
        find.byIcon(Icons.remove_circle_outline).first,
      );
      await tester.pumpAndSettle();

      expect(find.text('3'), findsNothing);
      expect(find.text('2'), findsOneWidget);
    });

    testWidgets('negative discount prevents checkout',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SalesScreen()),
      );

      final discountField = find.byType(TextField).last;

      await tester.ensureVisible(discountField);
      await tester.enterText(discountField, '-10');
      await tester.pumpAndSettle();

      expect(
        find.text('Discount cannot be negative.'),
        findsOneWidget,
      );

      final buttonFinder = find.ancestor(
        of: find.text('Complete Sale'),
        matching: find.byType(ElevatedButton),
      );

      expect(
        tester.widget<ElevatedButton>(buttonFinder).onPressed,
        isNull,
      );
    });

    testWidgets('discount greater than subtotal prevents checkout',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SalesScreen()),
      );

      final discountField = find.byType(TextField).last;

      await tester.ensureVisible(discountField);
      await tester.enterText(discountField, '5000');
      await tester.pumpAndSettle();

      expect(
        find.text('Discount cannot exceed the subtotal.'),
        findsOneWidget,
      );

      final buttonFinder = find.ancestor(
        of: find.text('Complete Sale'),
        matching: find.byType(ElevatedButton),
      );

      expect(
        tester.widget<ElevatedButton>(buttonFinder).onPressed,
        isNull,
      );
    });

    testWidgets('empty cart prevents checkout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(home: SalesScreen()),
      );

      // Initial cart: Rice quantity 2 and Sugar quantity 1.
      // Remove Rice twice and Sugar once.
      for (int i = 0; i < 3; i++) {
        final removeButton =
            find.byIcon(Icons.remove_circle_outline).first;

        await tester.ensureVisible(removeButton);
        await tester.tap(removeButton);
        await tester.pumpAndSettle();
      }

      expect(find.text('No products added yet.'), findsOneWidget);

      final buttonFinder = find.ancestor(
        of: find.text('Complete Sale'),
        matching: find.byType(ElevatedButton),
      );

      expect(
        tester.widget<ElevatedButton>(buttonFinder).onPressed,
        isNull,
      );
    });
  });
}
