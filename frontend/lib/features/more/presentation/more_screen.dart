import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/auth_controller.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/widgets/stitch_components.dart';

class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(authControllerProvider);
    final session = auth.session;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        Semantics(
          header: true,
          child: Text(
            'More',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          session?.shop.name ?? 'Your shop',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        StitchSectionHeader(title: 'Catalogue & stock'),
        const SizedBox(height: AppSpacing.sm),
        _MoreGroup(children: [
          _MoreRow(
            label: 'Products',
            icon: Icons.category_outlined,
            badge: 'Existing',
            onTap: () => context.go('/products'),
          ),
          _MoreRow(
            label: 'Categories',
            icon: Icons.label_outline,
            badge: 'Existing',
            onTap: () => context.go('/categories'),
          ),
        ]),
        const SizedBox(height: AppSpacing.lg),
        StitchSectionHeader(title: 'Purchases, accounts & reports'),
        const SizedBox(height: AppSpacing.sm),
        _MoreGroup(children: [
          _MoreRow(
            label: 'Purchases',
            icon: Icons.shopping_cart_outlined,
            badge: 'Existing',
            onTap: () => context.go('/purchases'),
          ),
          _MoreRow(
            label: 'Customers',
            icon: Icons.person_outline,
            badge: 'To wire',
            onTap: () => context.go('/customers'),
          ),
          _MoreRow(
            label: 'Suppliers',
            icon: Icons.local_shipping_outlined,
            badge: 'To wire',
            onTap: () => context.go('/suppliers'),
          ),
          _MoreRow(
            label: 'Reports',
            icon: Icons.summarize_outlined,
            badge: 'To wire',
            onTap: () => context.go('/reports'),
          ),
        ]),
        const SizedBox(height: AppSpacing.lg),
        StitchSectionHeader(title: 'Shop & connection'),
        const SizedBox(height: AppSpacing.sm),
        _MoreGroup(children: [
          _MoreRow(
            label: 'Shop profile',
            icon: Icons.storefront_outlined,
            badge: 'To wire',
            onTap: () => context.go('/shop-profile'),
          ),
          _MoreRow(
            label: 'Backend connection',
            icon: Icons.dns_outlined,
            badge: 'Existing',
            onTap: () => context.go('/backend-setup'),
          ),
        ]),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          height: 48,
          child: OutlinedButton.icon(
          onPressed: auth.isSubmitting
              ? null
              : () => ref.read(authControllerProvider.notifier).logout(),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Sign out'),
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.error,
              side: const BorderSide(color: AppColors.error),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _MoreGroup extends StatelessWidget {
  const _MoreGroup({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return StitchSurface(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var index = 0; index < children.length; index++) ...[
            children[index],
            if (index != children.length - 1) const Divider(height: 1),
          ],
        ],
      ),
    );
  }
}

class _MoreRow extends StatelessWidget {
  const _MoreRow({
    required this.label,
    required this.icon,
    required this.badge,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final String badge;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final existing = badge == 'Existing';
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.sm,
        ),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            children: [
              Icon(
                icon,
                size: 22,
                color: existing
                    ? AppColors.primary
                    : AppColors.secondaryText,
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  label,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              StitchStatusBadge(
                label: badge,
                tone: existing
                    ? StitchStatusTone.positive
                    : StitchStatusTone.neutral,
              ),
              const SizedBox(width: 8),
              const Icon(
                Icons.chevron_right,
                size: 20,
                color: AppColors.secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
