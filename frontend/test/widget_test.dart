import 'package:dukaan_manager/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('Intern4DemoApp renders module navigation items', (tester) async {
    await tester.pumpWidget(const Intern4DemoApp());
    expect(find.text('Dukaan Manager (Intern 4)'), findsOneWidget);
    expect(find.text('Customers'), findsOneWidget);
    expect(find.text('Suppliers'), findsOneWidget);
  });
}
