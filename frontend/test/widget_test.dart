import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:dukaan_manager/app/dukaan_app.dart';

void main() {
  testWidgets('shows backend setup when API URL is not configured', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(const ProviderScope(child: DukaanApp()));

    expect(find.text('Connect to Dukaan Manager'), findsOneWidget);
    expect(find.text('Test connection and continue'), findsOneWidget);
  });
}
