import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../core/design/app_colors.dart';

class _Destination {
  const _Destination(this.label, this.path, this.icon);

  final String label;
  final String path;
  final IconData icon;
}

const _phoneDestinations = [
  _Destination('Home', '/home', Icons.home_outlined),
  _Destination('Sales', '/sales', Icons.receipt_long_outlined),
  _Destination('Inventory', '/inventory', Icons.inventory_2_outlined),
  _Destination('More', '/more', Icons.menu),
];

const _tabletDestinations = [
  _Destination('Home', '/home', Icons.home_outlined),
  _Destination('Sales', '/sales', Icons.receipt_long_outlined),
  _Destination('Purchases', '/purchases', Icons.shopping_cart_outlined),
  _Destination('Inventory', '/inventory', Icons.inventory_2_outlined),
  _Destination('Accounts', '/accounts', Icons.groups_outlined),
  _Destination('Reports', '/reports', Icons.summarize_outlined),
  _Destination('More', '/more', Icons.menu),
];

class ResponsiveAppShell extends ConsumerWidget {
  const ResponsiveAppShell({
    required this.location,
    required this.child,
    super.key,
  });

  final String location;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isTablet = MediaQuery.sizeOf(context).width >= 768;
    final destinations = isTablet ? _tabletDestinations : _phoneDestinations;
    var selectedIndex = destinations.indexWhere(
      (destination) =>
          destination.path == location ||
          (destination.path == '/inventory' &&
          (location == '/products' || location.startsWith('/stock'))) ||
          (destination.path == '/accounts' &&
              (location == '/customers' ||
                  location == '/suppliers')) ||
          (destination.path == '/reports' && location == '/reports') ||
          (destination.path == '/more' &&
              (location == '/purchases' ||
                  location == '/categories' ||
                  location == '/customers' ||
                  location == '/suppliers' ||
                  location == '/accounts' ||
                  location == '/shop-profile' ||
                  location == '/reports' ||
                  location == '/settings')),
    );
    if (selectedIndex < 0) selectedIndex = 0;

    return Scaffold(
      body: isTablet
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: selectedIndex,
                  onDestinationSelected: (index) =>
                      context.go(destinations[index].path),
                  labelType: NavigationRailLabelType.all,
                  backgroundColor: AppColors.surface,
                  minWidth: 88,
                  scrollable: true,
                  indicatorColor: AppColors.sage,
                  destinations: [
                    for (final destination in destinations)
                      NavigationRailDestination(
                        icon: Icon(destination.icon),
                        selectedIcon: Icon(destination.icon),
                        label: Text(destination.label),
                      ),
                  ],
                ),
                const VerticalDivider(width: 1, color: AppColors.border),
                Expanded(
                  child: Align(
                    alignment: Alignment.topCenter,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: child,
                    ),
                  ),
                ),
              ],
            )
          : child,
      bottomNavigationBar: isTablet
          ? null
          : NavigationBar(
              selectedIndex: selectedIndex,
              onDestinationSelected: (index) =>
                  context.go(destinations[index].path),
              destinations: [
                for (final destination in destinations)
                  NavigationDestination(
                    icon: Icon(destination.icon),
                    selectedIcon: Icon(destination.icon, fill: 1),
                    label: destination.label,
                  ),
              ],
            ),
    );
  }
}
