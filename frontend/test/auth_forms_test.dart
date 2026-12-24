import 'package:dukaan_manager/core/design/app_theme.dart';
import 'package:dukaan_manager/features/auth/presentation/login_screen.dart';
import 'package:dukaan_manager/features/auth/presentation/register_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('login form reports required and invalid email fields', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.light, home: LoginScreen()),
      ),
    );

    await tester.ensureVisible(find.text('Login to your shop'));
    await tester.tap(find.text('Login to your shop'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your password'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email address'),
      'not-an-email',
    );
    await tester.ensureVisible(find.text('Login to your shop'));
    await tester.tap(find.text('Login to your shop'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid email address'), findsOneWidget);
  });

  testWidgets('registration form validates required data and password length', (
    tester,
  ) async {
    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(theme: AppTheme.light, home: RegisterScreen()),
      ),
    );

    await tester.ensureVisible(find.text('Create your shop'));
    await tester.tap(find.text('Create your shop'));
    await tester.pumpAndSettle();
    expect(find.text('Enter your name'), findsOneWidget);
    expect(find.text('Enter your email address'), findsOneWidget);
    expect(find.text('Enter your shop name'), findsOneWidget);
    expect(find.text('Use at least 8 characters'), findsOneWidget);
  });
}
