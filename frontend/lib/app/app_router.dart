import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/auth/auth_controller.dart';
import '../core/auth/auth_state.dart';
import '../core/widgets/app_states.dart';
import '../features/auth/presentation/login_screen.dart';
import '../features/auth/presentation/register_screen.dart';
import '../features/catalogue/presentation/categories_screen.dart';
import '../features/catalogue/presentation/products_screen.dart';
import '../features/dashboard/presentation/dashboard_screen.dart';
import '../features/inventory/presentation/inventory_screen.dart';
import '../features/more/presentation/more_screen.dart';
import '../features/settings/presentation/backend_setup_screen.dart';
import '../features/accounts/presentation/accounts_screen.dart';
import '../features/reports/presentation/reports_screen.dart';
import '../features/settings/presentation/shop_profile_screen.dart';
import '../features/inventory/presentation/stock_detail_screen.dart';
import '../features/transactions/data/transaction_models.dart';
import '../features/transactions/presentation/transactions_screen.dart';
import 'responsive_app_shell.dart';

final appRouterProvider = Provider<GoRouter>((ref) {
  final router = GoRouter(
    initialLocation: '/loading',
    redirect: (context, state) {
      final auth = ref.read(authControllerProvider);
      final path = state.uri.path;
      final isAuthPage = path == '/login' || path == '/register';
      if (path == '/backend-setup') return null;

      if (auth.status == AuthStatus.checking) {
        return path == '/loading' ? null : '/loading';
      }
      if (auth.status == AuthStatus.failed) {
        return path == '/startup-error' ? null : '/startup-error';
      }
      if (auth.status == AuthStatus.signedOut && !isAuthPage) {
        return '/login';
      }
      if (auth.status == AuthStatus.signedIn &&
          (isAuthPage ||
              path == '/loading' ||
              path == '/startup-error' ||
              path == '/backend-setup')) {
        return '/home';
      }
      return null;
    },
    routes: [
      GoRoute(
        path: '/loading',
        builder: (context, state) =>
            const LoadingState(message: 'Preparing your shop'),
      ),
      GoRoute(
        path: '/startup-error',
        builder: (context, state) => StartupErrorScreen(
          message:
              ref.read(authControllerProvider).errorMessage ??
              'Could not reach the backend. Check the URL and connection.',
          onRetry: () =>
              ref.read(authControllerProvider.notifier).restoreSession(),
          onSignIn: () => ref.read(authControllerProvider.notifier).logout(),
          onChangeBackend: () => context.go('/backend-setup'),
        ),
      ),
      GoRoute(
        path: '/backend-setup',
        builder: (context, state) => const BackendSetupScreen(),
      ),
      GoRoute(
        path: '/login',
        builder: (context, state) => LoginScreen(
          registered: state.uri.queryParameters['registered'] == '1',
        ),
      ),
      GoRoute(
        path: '/register',
        builder: (context, state) => const RegisterScreen(),
      ),
      ShellRoute(
        builder: (context, state, child) =>
            ResponsiveAppShell(location: state.uri.path, child: child),
        routes: [
          GoRoute(
            path: '/home',
            builder: (context, state) => const DashboardScreen(),
          ),
          GoRoute(
            path: '/stock',
            builder: (context, state) => const InventoryScreen(),
          ),
          GoRoute(
            path: '/sales',
            builder: (context, state) =>
                const TransactionsScreen(kind: TransactionKind.sale),
          ),
          GoRoute(
            path: '/more',
            builder: (context, state) => const MoreScreen(),
          ),
          GoRoute(
            path: '/products',
            builder: (context, state) => const ProductsScreen(),
          ),
          GoRoute(
            path: '/categories',
            builder: (context, state) => const CategoriesScreen(),
          ),
          GoRoute(
            path: '/inventory',
            builder: (context, state) => const InventoryScreen(),
          ),
          GoRoute(
            path: '/inventory/:productId',
            builder: (context, state) => StockDetailScreen(
              productId: int.parse(state.pathParameters['productId']!),
            ),
          ),
          GoRoute(
            path: '/purchases',
            builder: (context, state) =>
                const TransactionsScreen(kind: TransactionKind.purchase),
          ),
          GoRoute(
            path: '/customers',
            builder: (context, state) =>
                const AccountsScreen(kind: AccountKind.customers),
          ),
          GoRoute(
            path: '/suppliers',
            builder: (context, state) =>
                const AccountsScreen(kind: AccountKind.suppliers),
          ),
          GoRoute(
            path: '/accounts',
            builder: (context, state) =>
                const AccountsScreen(kind: AccountKind.customers),
          ),
          GoRoute(
            path: '/reports',
            builder: (context, state) => const ReportsScreen(),
          ),
          GoRoute(
            path: '/shop-profile',
            builder: (context, state) => const ShopProfileScreen(),
          ),
          GoRoute(
            path: '/settings',
            builder: (context, state) => const ShopProfileScreen(),
          ),
        ],
      ),
    ],
  );

  ref.listen<AuthState>(authControllerProvider, (previous, next) {
    router.refresh();
  });
  ref.onDispose(router.dispose);
  return router;
});
