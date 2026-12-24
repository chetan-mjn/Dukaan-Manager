import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';

class DashboardScreen extends ConsumerStatefulWidget {
  const DashboardScreen({super.key});

  @override
  ConsumerState<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends ConsumerState<DashboardScreen> {
  Map<String, dynamic>? _dashboard;
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final client = ref.read(apiClientProvider);
      final response = await client.get('/api/v1/dashboard');
      if (response.data is! Map) {
        throw const FormatException('Invalid dashboard response');
      }
      if (!mounted) return;
      setState(() {
        _dashboard = (response.data as Map).cast<String, dynamic>();
      });
    } on DioException catch (error) {
      final exception = ApiException.fromDio(error);
      handleUnauthorizedSession(ref, exception);
      if (mounted) setState(() => _error = exception.message);
    } on Object {
      if (mounted) {
        setState(() => _error = 'Could not load dashboard data.');
      }
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 768;
    final session = ref.watch(authControllerProvider).session;
    final text = Theme.of(context).textTheme;
    final data = _dashboard;

    Widget action(String label, IconData icon, String path, {bool primary = false}) {
      final style = ButtonStyle(
        minimumSize: const WidgetStatePropertyAll(Size(48, 48)),
        shape: WidgetStatePropertyAll(
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        ),
      );
      return primary
          ? FilledButton.icon(
              style: style.copyWith(backgroundColor: const WidgetStatePropertyAll(AppColors.primary)),
              onPressed: () => context.go(path),
              icon: Icon(icon, size: 20),
              label: Text(label),
            )
          : OutlinedButton.icon(
              style: style.copyWith(backgroundColor: const WidgetStatePropertyAll(AppColors.surface)),
              onPressed: () => context.go(path),
              icon: Icon(icon, size: 20),
              label: Text(label),
            );
    }

    Widget metric(String label, Object? value, {String? path, String? note, bool money = true, Color? color}) => _Tile(
      onTap: path == null ? null : () => context.go(path),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: text.bodySmall),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              money ? _money(value) : '${value ?? 0}',
              style: text.headlineLarge?.copyWith(
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          if (note != null) ...[const SizedBox(height: 4), Text(note, style: text.bodySmall)],
        ],
      ),
    );

    Widget row(List<Widget> items) => IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (i, item) in items.indexed) ...[
            if (i > 0) const SizedBox(width: AppSpacing.md),
            Expanded(child: item),
          ],
        ],
      ),
    );

    Widget section(String title, Widget body) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.xl),
        Text(title, style: text.labelLarge),
        const SizedBox(height: AppSpacing.md),
        body,
      ],
    );

    final sales = metric('Sales today', data?['sales_today'], path: '/sales', note: 'View sales');
    final purchases = metric('Purchases today', data?['purchases_today'], path: '/purchases', note: 'View purchases');
    final collections = metric('Customer payments collected today', data?['collections_today'], color: AppColors.primary);
    final customers = metric('Customer outstanding', data?['customer_outstanding'], path: '/customers');
    final suppliers = metric('Supplier outstanding', data?['supplier_outstanding'], path: '/suppliers');

    return Column(
      children: [
        Material(
          color: AppColors.surface,
          child: Container(
            width: double.infinity,
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg, vertical: AppSpacing.sm),
            decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: AppColors.border))),
            child: SafeArea(
              bottom: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Semantics(header: true, child: Text(session?.shop.name ?? 'Your shop', style: text.titleLarge)),
                  Text('Today • ${_dateLabel(DateTime.now())}', style: text.bodySmall),
                ],
              ),
            ),
          ),
        ),
        Expanded(
          child: RefreshIndicator(
            onRefresh: _load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
              children: [
                Align(
                  alignment: Alignment.topLeft,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        if (wide)
                          Wrap(
                            spacing: AppSpacing.md,
                            runSpacing: AppSpacing.md,
                            children: [
                              action('New sale', Icons.add, '/sales', primary: true),
                              action('New purchase', Icons.add_shopping_cart, '/purchases'),
                              action('Record customer payment', Icons.payments_outlined, '/customers'),
                            ],
                          )
                        else
                          row([
                            action('New sale', Icons.add, '/sales', primary: true),
                            action('New purchase', Icons.add_shopping_cart, '/purchases'),
                          ]),
                        if (_loading && data == null)
                          const Padding(
                            padding: EdgeInsets.all(48),
                            child: Center(child: CircularProgressIndicator()),
                          )
                        else if (_error != null)
                          section(
                            _error!,
                            OutlinedButton(onPressed: _load, child: const Text('Try again')),
                          )
                        else ...[
                          section(
                            'Today\'s activity',
                            wide
                                ? row([sales, purchases, collections])
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [
                                      row([sales, purchases]),
                                      const SizedBox(height: AppSpacing.md),
                                      collections,
                                    ],
                                  ),
                          ),
                          section(
                            'Outstanding balances',
                            wide
                                ? row([customers, suppliers])
                                : Column(
                                    crossAxisAlignment: CrossAxisAlignment.stretch,
                                    children: [customers, const SizedBox(height: AppSpacing.md), suppliers],
                                  ),
                          ),
                          section(
                            'Catalogue & stock',
                            row([
                              metric('Active products', data?['product_count'], path: '/products', money: false),
                              metric('Low-stock alerts', data?['low_stock_count'], path: '/inventory', money: false, color: AppColors.warning),
                            ]),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({required this.child, this.onTap});

  final Widget child;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
    color: AppColors.surface,
    clipBehavior: Clip.antiAlias,
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
      side: const BorderSide(color: AppColors.border),
    ),
    child: InkWell(
      onTap: onTap,
      child: Padding(padding: const EdgeInsets.all(AppSpacing.lg), child: child),
    ),
  );
}

String _dateLabel(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  return '${date.day} ${months[date.month - 1]} ${date.year}';
}

String _money(Object? value) {
  final text = value?.toString() ?? '0';
  final normalized = text.replaceAll(',', '');
  final parts = normalized.split('.');
  final whole = parts.first;
  final fraction = parts.length > 1
      ? parts[1].padRight(2, '0').substring(0, 2)
      : '00';
  final sign = whole.startsWith('-');
  final digits = sign ? whole.substring(1) : whole;
  final grouped = _indianGroup(digits);
  return '${sign ? '-' : ''}₹$grouped.$fraction';
}

String _indianGroup(String digits) {
  var value = digits;
  if (value.length <= 3) return value;
  final lastThree = value.substring(value.length - 3);
  value = value.substring(0, value.length - 3);
  final groups = <String>[];
  while (value.length > 2) {
    groups.insert(0, value.substring(value.length - 2));
    value = value.substring(0, value.length - 2);
  }
  if (value.isNotEmpty) groups.insert(0, value);
  return '${groups.join(',')},$lastThree';
}
