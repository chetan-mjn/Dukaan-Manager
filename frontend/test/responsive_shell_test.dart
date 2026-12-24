import 'package:dukaan_manager/app/responsive_app_shell.dart';
import 'package:dukaan_manager/core/design/app_theme.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('phone shell maps category pages to the More destination', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(390, 844);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ResponsiveAppShell(
            location: '/categories',
            child: SizedBox(),
          ),
        ),
      ),
    );

    expect(
      tester.widget<NavigationBar>(find.byType(NavigationBar)).selectedIndex,
      3,
    );
    expect(find.byType(NavigationRail), findsNothing);
  });

  testWidgets('tablet shell maps category pages to More', (tester) async {
    tester.view.physicalSize = const Size(1100, 800);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      ProviderScope(
        child: MaterialApp(
          theme: AppTheme.light,
          home: const ResponsiveAppShell(
            location: '/categories',
            child: SizedBox(),
          ),
        ),
      ),
    );

    expect(
      tester.widget<NavigationRail>(find.byType(NavigationRail)).selectedIndex,
      7,
    );
    expect(find.byType(NavigationBar), findsNothing);
  });
}
