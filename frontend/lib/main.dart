import 'package:flutter/material.dart';

import 'features/customers/screens/customer_list_screen.dart';
import 'features/ledger/screens/customer_credit_overview_screen.dart';
import 'features/ledger/screens/customer_outstanding_report_screen.dart';
import 'features/ledger/screens/supplier_outstanding_report_screen.dart';
import 'features/payments/screens/customer_payment_screen.dart';
import 'features/payments/screens/supplier_payment_screen.dart';
import 'features/suppliers/screens/supplier_list_screen.dart';

/// TEMPORARY: Standalone launcher for Intern 4's module demo until Intern 1
/// provides the main app shell and navigation.
void main() {
  runApp(const Intern4DemoApp());
}

class Intern4DemoApp extends StatelessWidget {
  const Intern4DemoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dukaan Manager - Intern 4 Demo',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        cardTheme: CardThemeData(
          elevation: 1,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
        ),
        inputDecorationTheme: const InputDecorationTheme(
          border: OutlineInputBorder(),
        ),
      ),
      home: const _Intern4HomeScreen(),
    );
  }
}

class _Intern4HomeScreen extends StatelessWidget {
  const _Intern4HomeScreen();

  @override
  Widget build(BuildContext context) {
    final primary = Theme.of(context).colorScheme.primary;

    final items = <_DemoNavItem>[
      _DemoNavItem(
        title: 'Customers',
        subtitle: 'List, search, add/edit, details & ledger',
        icon: Icons.people,
        tint: primary,
        builder: () => const CustomerListScreen(),
      ),
      _DemoNavItem(
        title: 'Receive Customer Payment',
        subtitle: 'Full & partial udhar repayments',
        icon: Icons.payments,
        tint: Colors.green.shade700,
        builder: () => const CustomerPaymentScreen(),
      ),
      _DemoNavItem(
        title: 'Customer Credit & Overdue',
        subtitle: 'Overdue balances & credit-limit utilisation',
        icon: Icons.warning_amber,
        tint: Colors.red.shade700,
        builder: () => const CustomerCreditOverviewScreen(),
      ),
      _DemoNavItem(
        title: 'Suppliers',
        subtitle: 'List, search, add/edit, details & ledger',
        icon: Icons.store,
        tint: primary,
        builder: () => const SupplierListScreen(),
      ),
      _DemoNavItem(
        title: 'Make Supplier Payment',
        subtitle: 'Full & partial payments to suppliers',
        icon: Icons.account_balance_wallet,
        tint: Colors.green.shade700,
        builder: () => const SupplierPaymentScreen(),
      ),
      _DemoNavItem(
        title: 'Customer Outstanding Report',
        subtitle: 'Customer dues with date-range filter',
        icon: Icons.bar_chart,
        tint: Colors.orange.shade800,
        builder: () => const CustomerOutstandingReportScreen(),
      ),
      _DemoNavItem(
        title: 'Supplier Outstanding Report',
        subtitle: 'Supplier payables with date-range filter',
        icon: Icons.receipt_long,
        tint: Colors.grey.shade700,
        builder: () => const SupplierOutstandingReportScreen(),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: const Text('Dukaan Manager (Intern 4)'),
      ),
      body: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 10),
        itemBuilder: (context, index) {
          final item = items[index];
          return Semantics(
            button: true,
            label: '${item.title}: ${item.subtitle}',
            child: Tooltip(
              message: item.subtitle,
              child: Card(
                elevation: 1,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                  side: BorderSide(color: Colors.grey.shade200),
                ),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => item.builder()),
                  ),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 56),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          CircleAvatar(
                            radius: 22,
                            backgroundColor:
                                item.tint.withValues(alpha: 0.12),
                            child: Icon(
                              item.icon,
                              color: item.tint,
                              size: 22,
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  item.title,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  item.subtitle,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: Colors.grey.shade600,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Icon(
                            Icons.chevron_right,
                            color: Colors.grey.shade600,
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _DemoNavItem {
  const _DemoNavItem({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.tint,
    required this.builder,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color tint;
  final Widget Function() builder;
}
