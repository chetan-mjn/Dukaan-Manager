import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/auth/auth_controller.dart';
import '../core/config/app_config.dart';
import '../core/design/app_theme.dart';
import '../features/settings/presentation/backend_setup_screen.dart';
import 'app_router.dart';

class DukaanApp extends ConsumerStatefulWidget {
  const DukaanApp({super.key});

  @override
  ConsumerState<DukaanApp> createState() => _DukaanAppState();
}

class _DukaanAppState extends ConsumerState<DukaanApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (ref.read(appConfigProvider).isValid) {
        ref.read(authControllerProvider.notifier).restoreSession();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final config = ref.watch(appConfigProvider);
    if (!config.isValid) {
      return MaterialApp(
        title: 'Dukaan Manager',
        theme: AppTheme.light,
        home: const BackendSetupScreen(),
      );
    }

    final router = ref.watch(appRouterProvider);
    return MaterialApp.router(
      title: 'Dukaan Manager',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      routerConfig: router,
    );
  }
}
