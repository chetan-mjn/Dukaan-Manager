import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_exception.dart';
import '../../catalogue/data/catalogue_models.dart';
import '../../catalogue/data/catalogue_repository.dart';
import '../../transactions/data/transaction_models.dart';
import '../../transactions/data/transaction_repository.dart';
import '../../../core/widgets/stitch_components.dart';

class InventoryScreen extends ConsumerStatefulWidget {
  const InventoryScreen({super.key});

  @override
  ConsumerState<InventoryScreen> createState() => _InventoryScreenState();
}

class _InventoryScreenState extends ConsumerState<InventoryScreen> {
  static const _pageSize = 50;

  final _searchController = TextEditingController();
  List<Category> _categories = const [];
  List<StockItem> _items = const [];
  int? _categoryId;
  bool? _isActive;
  bool _lowStockOnly = false;
  int _total = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait<Object>([
        ref.read(catalogueRepositoryProvider).listCategories(),
        ref
            .read(transactionRepositoryProvider)
            .listStock(
              limit: _pageSize,
              search: _searchController.text,
              categoryId: _categoryId,
              isActive: _isActive,
              lowStockOnly: _lowStockOnly,
            ),
      ]);
      if (!mounted) return;
      final page = results[1] as StockPage;
      setState(() {
        _categories = results[0] as List<Category>;
        _items = page.items;
        _total = page.total;
      });
    } on Object catch (error) {
      if (mounted) {
        handleUnauthorizedSession(ref, error);
        setState(() => _errorMessage = _errorText(error));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _items.length >= _total) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await ref
          .read(transactionRepositoryProvider)
          .listStock(
            offset: _items.length,
            limit: _pageSize,
            search: _searchController.text,
            categoryId: _categoryId,
            isActive: _isActive,
            lowStockOnly: _lowStockOnly,
          );
      if (mounted) {
        setState(() => _items = [..._items, ...page.items]);
      }
    } on Object catch (error) {
      if (mounted) {
        handleUnauthorizedSession(ref, error);
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(_errorText(error))));
      }
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Semantics(
              header: true,
              child: Text(
                'Inventory',
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Current stock from recorded purchases and sales.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _searchController,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _load(),
              decoration: InputDecoration(
                labelText: 'Search product name or barcode',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search inventory',
                  onPressed: _load,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              children: [
                SizedBox(
                  width: 240,
                  child: DropdownButtonFormField<int?>(
                    initialValue: _categoryId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Category'),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('All categories'),
                      ),
                      ..._categories.map(
                        (category) => DropdownMenuItem<int?>(
                          value: category.id,
                          child: Text(category.name),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _categoryId = value);
                      _load();
                    },
                  ),
                ),
                SizedBox(
                  width: 200,
                  child: DropdownButtonFormField<bool?>(
                    initialValue: _isActive,
                    isExpanded: true,
                    decoration: const InputDecoration(
                      labelText: 'Product status',
                    ),
                    items: const [
                      DropdownMenuItem<bool?>(
                        value: null,
                        child: Text('All products'),
                      ),
                      DropdownMenuItem<bool?>(
                        value: true,
                        child: Text('Active'),
                      ),
                      DropdownMenuItem<bool?>(
                        value: false,
                        child: Text('Inactive'),
                      ),
                    ],
                    onChanged: (value) {
                      setState(() => _isActive = value);
                      _load();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            FilterChip(
              label: const Text('Low stock only'),
              selected: _lowStockOnly,
              avatar: const Icon(Icons.warning_amber_outlined, size: 18),
              onSelected: (value) {
                setState(() => _lowStockOnly = value);
                _load();
              },
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_errorMessage != null)
              _InventoryErrorPanel(message: _errorMessage!, onRetry: _load)
            else if (_items.isEmpty)
              const Card(
                child: Padding(
                  padding: EdgeInsets.all(AppSpacing.xl),
                  child: Text(
                    'No products match these inventory filters.',
                    textAlign: TextAlign.center,
                  ),
                ),
              )
            else ...[
              Text(
                '$_total ${_total == 1 ? 'product' : 'products'}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final item in _items)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _InventoryProductCard(
                    item: item,
                    onTap: () => context.push('/inventory/${item.productId}'),
                  ),
                ),
              if (_items.length < _total)
                Center(
                  child: TextButton(
                    onPressed: _isLoadingMore ? null : _loadMore,
                    child: _isLoadingMore
                        ? const CircularProgressIndicator()
                        : const Text('Load more'),
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

class _InventoryProductCard extends StatelessWidget {
  const _InventoryProductCard({
    required this.item,
    required this.onTap,
  });

  final StockItem item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final balance = double.tryParse(item.balanceStock) ?? 0;
    final tone = !item.isActive
        ? StitchStatusTone.neutral
        : item.isLowStock
        ? StitchStatusTone.warning
        : StitchStatusTone.positive;
    final status = !item.isActive
        ? 'Inactive'
        : item.isLowStock
        ? 'Low stock'
        : 'In stock';
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: StitchSurface(
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.productName,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${item.productCode ?? '—'}'
                      '${item.categoryName == null ? '' : ' • ${item.categoryName}'}',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        fontFeatures: const [
                          FontFeature.tabularFigures(),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              StitchStatusBadge(
                label: status,
                tone: tone,
                icon: item.isLowStock
                    ? Icons.warning_amber_outlined
                    : !item.isActive
                    ? Icons.pause_circle_outline
                    : Icons.check_circle_outline,
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          const Divider(height: 1),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              _StockColumn('Open', item.openingStock),
              _StockColumn('In / out',
                  '${item.totalPurchaseQty} / ${item.totalSaleQty}',
                  flex: 2),
              _StockColumn('Adjust', item.adjustmentQty),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      'Balance',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    Text(
                      '${item.balanceStock} ${item.unit}',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: balance <= 0
                            ? AppColors.error
                            : item.isLowStock
                            ? AppColors.warning
                            : AppColors.text,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Align(
            alignment: Alignment.centerLeft,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Purchased: ${item.totalPurchaseQty} · Sold: ${item.totalSaleQty}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                Text(
                  'Minimum level: ${item.minimumStockLevel} ${item.unit}',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
      ),
    );
  }
}

class _StockColumn extends StatelessWidget {
  const _StockColumn(this.label, this.value, {this.flex = 1});

  final String label;
  final String value;
  final int flex;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      flex: flex,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: Theme.of(context).textTheme.bodySmall),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodySmall?.copyWith(
              color: AppColors.text,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

class _InventoryErrorPanel extends StatelessWidget {
  const _InventoryErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Column(
        children: [
          Text(message, textAlign: TextAlign.center),
          const SizedBox(height: AppSpacing.sm),
          TextButton.icon(
            onPressed: onRetry,
            icon: const Icon(Icons.refresh),
            label: const Text('Try again'),
          ),
        ],
      ),
    ),
  );
}

String _errorText(Object error) => error is ApiException
    ? error.message
    : 'Could not load inventory. Please try again.';

