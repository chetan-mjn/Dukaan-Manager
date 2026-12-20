
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:frontend/features/sales/sales_screen.dart';

void main() {
  group('Sales Cart Edge Case Tests', () {
    testWidgets('empty cart prevents checkout', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SalesScreen(token: 'test-token'),
        ),
      );

      await tester.pump();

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

    testWidgets('API failure displays retry option', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: SalesScreen(token: 'test-token'),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Unable to load products.'), findsOneWidget);
      expect(find.text('Retry'), findsOneWidget);
    });
  });
}
