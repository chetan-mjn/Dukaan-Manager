import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/barcode_scanner_dialog.dart';
import '../data/catalogue_models.dart';
import '../data/catalogue_repository.dart';

class ProductsScreen extends ConsumerStatefulWidget {
  const ProductsScreen({super.key});

  @override
  ConsumerState<ProductsScreen> createState() => _ProductsScreenState();
}

class _ProductsScreenState extends ConsumerState<ProductsScreen> {
  static const _pageSize = 50;

  final _searchController = TextEditingController();
  List<Category> _categories = const [];
  List<Product> _products = const [];
  int? _categoryId;
  int _total = 0;
  bool _showInactive = false;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitial();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadInitial() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final repository = ref.read(catalogueRepositoryProvider);
      final results = await Future.wait([
        repository.listCategories(),
        repository.listProducts(
          limit: _pageSize,
          search: _searchController.text,
          categoryId: _categoryId,
          isActive: !_showInactive,
        ),
      ]);
      if (!mounted) return;
      setState(() {
        _categories = results[0] as List<Category>;
        final page = results[1] as ProductPage;
        _products = page.items;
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

  Future<void> _search() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final page = await ref
          .read(catalogueRepositoryProvider)
          .listProducts(
            limit: _pageSize,
            search: _searchController.text,
            categoryId: _categoryId,
            isActive: !_showInactive,
          );
      if (mounted) {
        setState(() {
          _products = page.items;
          _total = page.total;
        });
      }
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
    if (_isLoadingMore || _products.length >= _total) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await ref
          .read(catalogueRepositoryProvider)
          .listProducts(
            offset: _products.length,
            limit: _pageSize,
            search: _searchController.text,
            categoryId: _categoryId,
            isActive: !_showInactive,
          );
      if (mounted) {
        setState(() {
          _products = [..._products, ...page.items];
          _total = page.total;
        });
      }
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _editProduct([Product? product]) async {
    final result = await showDialog<ProductEditorResult>(
      context: context,
      builder: (context) =>
          ProductEditorDialog(categories: _categories, product: product),
    );
    if (result == null) return;
    if (result.existingProduct case final existingProduct?) {
      await _editProduct(existingProduct);
      return;
    }
    final values = result.values;
    if (values == null) return;
    try {
      final repository = ref.read(catalogueRepositoryProvider);
      if (product == null) {
        await repository.createProduct(values);
      } else {
        await repository.updateProduct(product.id, values);
      }
      await _search();
    } on Object catch (error) {
      _reportError(error);
    }
  }

  Future<void> _setProductActive(Product product, bool active) async {
    final action = active ? 'Reactivate' : 'Deactivate';
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('$action product?'),
        content: Text(
          active
              ? 'Make ${product.name} active again?'
              : 'Deactivate ${product.name}? It will be hidden from the active list.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      final repository = ref.read(catalogueRepositoryProvider);
      if (active) {
        await repository.updateProduct(product.id, {'is_active': true});
      } else {
        await repository.deactivateProduct(product.id);
      }
      await _search();
    } on Object catch (error) {
      _reportError(error);
    }
  }

  Future<void> _lookupBarcode() async {
    final controller = TextEditingController();
    final barcode = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Find by barcode'),
        content: TextField(
          controller: controller,
          autofocus: true,
          decoration: const InputDecoration(labelText: 'Barcode'),
          onSubmitted: (value) => Navigator.pop(context, value.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Find'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (barcode == null || barcode.isEmpty) return;
    await _findBarcode(barcode);
  }

  Future<void> _scanToLookup() async {
    final barcode = await showBarcodeScanner(context);
    if (barcode == null || barcode.isEmpty || !mounted) return;
    await _findBarcode(barcode);
  }

  Future<void> _findBarcode(String barcode) async {
    try {
      final product = await ref
          .read(catalogueRepositoryProvider)
          .getProductByBarcode(barcode);
      if (!mounted) return;
      setState(() {
        _searchController.text = barcode;
        _products = [product];
        _total = 1;
        _categoryId = null;
        _showInactive = false;
      });
    } on Object catch (error) {
      _showMessage(
        error is ApiException && error.statusCode == 404
            ? 'No active product matches barcode $barcode.'
            : _errorText(error),
      );
    }
  }

  void _showMessage(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  void _reportError(Object error) {
    if (!mounted) return;
    handleUnauthorizedSession(ref, error);
    _showMessage(_errorText(error));
  }

  @override
  Widget build(BuildContext context) {
    final categoryNames = {for (final item in _categories) item.id: item.name};
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading ? null : () => _editProduct(),
        icon: const Icon(Icons.add),
        label: const Text('Add product'),
      ),
      body: RefreshIndicator(
        onRefresh: _loadInitial,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      'Products',
                      style: Theme.of(context).textTheme.headlineMedium,
                    ),
                  ),
                ),
                IconButton(
                  tooltip: 'Find product by barcode',
                  onPressed: _lookupBarcode,
                  icon: const Icon(Icons.keyboard_outlined),
                ),
                IconButton(
                  tooltip: 'Scan barcode',
                  onPressed: _scanToLookup,
                  icon: const Icon(Icons.qr_code_scanner_outlined),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Your shop catalogue, loaded from the backend.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            const SizedBox(height: AppSpacing.md),
            TextField(
              controller: _searchController,
              maxLength: 100,
              textInputAction: TextInputAction.search,
              onSubmitted: (_) => _search(),
              decoration: InputDecoration(
                labelText: 'Search name or barcode',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  tooltip: 'Search',
                  onPressed: _search,
                  icon: const Icon(Icons.arrow_forward_rounded),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.sm),
            Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.center,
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
                      _search();
                    },
                  ),
                ),
                FilterChip(
                  tooltip: _showInactive
                      ? 'Show active products'
                      : 'Show inactive products',
                  label: Text(_showInactive ? 'Inactive' : 'Active'),
                  selected: _showInactive,
                  onSelected: (value) {
                    setState(() => _showInactive = value);
                    _search();
                  },
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.lg),
            if (_isLoading)
              Padding(
                padding: const EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: Semantics(
                    label: 'Loading products',
                    liveRegion: true,
                    child: CircularProgressIndicator(color: AppColors.primary),
                  ),
                ),
              )
            else if (_errorMessage != null)
              _ProductErrorPanel(message: _errorMessage!, onRetry: _loadInitial)
            else if (_products.isEmpty)
              const _ProductEmptyPanel()
            else ...[
              Text(
                '$_total ${_showInactive ? 'inactive' : 'active'} '
                'product${_total == 1 ? '' : 's'}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              ..._products.map(
                (product) => Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: Card(
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.md,
                        vertical: AppSpacing.xs,
                      ),
                      leading: CircleAvatar(
                        backgroundColor: product.isActive
                            ? AppColors.sage
                            : AppColors.border,
                        foregroundColor: AppColors.primary,
                        child: const Icon(Icons.inventory_2_outlined),
                      ),
                      title: Text(product.name),
                      subtitle: Text(
                        [
                          if (product.barcode != null) product.barcode!,
                          if (product.productCode != null) product.productCode!,
                          if (product.brand != null) product.brand!,
                          if (product.categoryId != null)
                            categoryNames[product.categoryId] ?? 'Category',
                          'Unit: ${product.unit}',
                          'Selling price: ${product.sellingPrice}',
                          if (product.purchasePrice != null)
                            'Purchase price: ${product.purchasePrice}',
                        ].join(' · '),
                      ),
                      isThreeLine: true,
                      trailing: PopupMenuButton<String>(
                        tooltip: 'Actions for ${product.name}',
                        onSelected: (action) {
                          if (action == 'edit') _editProduct(product);
                          if (action == 'status') {
                            _setProductActive(product, !product.isActive);
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'edit',
                            child: Text('Edit'),
                          ),
                          PopupMenuItem(
                            value: 'status',
                            child: Text(
                              product.isActive ? 'Deactivate' : 'Reactivate',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
              if (_products.length < _total)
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

class ProductEditorDialog extends ConsumerStatefulWidget {
  const ProductEditorDialog({
    required this.categories,
    this.product,
    this.initialBarcode,
    super.key,
  });

  final List<Category> categories;
  final Product? product;
  final String? initialBarcode;

  @override
  ConsumerState<ProductEditorDialog> createState() =>
      _ProductEditorDialogState();
}

class ProductEditorResult {
  const ProductEditorResult.values(this.values) : existingProduct = null;

  const ProductEditorResult.existing(this.existingProduct) : values = null;

  final Map<String, Object?>? values;
  final Product? existingProduct;
}

class _ProductEditorDialogState extends ConsumerState<ProductEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _productCodeController;
  late final TextEditingController _brandController;
  late final TextEditingController _mrpController;
  late final TextEditingController _minimumStockController;
  late final TextEditingController _openingStockController;
  late final TextEditingController _gstRateController;
  late final TextEditingController _imageUrlController;
  late final TextEditingController _sellingPriceController;
  late final TextEditingController _purchasePriceController;
  late final TextEditingController _unitController;
  int? _categoryId;

  @override
  void initState() {
    super.initState();
    final product = widget.product;
    _nameController = TextEditingController(text: product?.name ?? '');
    _barcodeController = TextEditingController(
      text: product?.barcode ?? widget.initialBarcode ?? '',
    );
    _productCodeController = TextEditingController(
      text: product?.productCode ?? '',
    );
    _brandController = TextEditingController(text: product?.brand ?? '');
    _mrpController = TextEditingController(text: product?.mrp ?? '');
    _minimumStockController = TextEditingController(
      text: product?.minimumStockLevel ?? '0',
    );
    _openingStockController = TextEditingController(
      text: product?.openingStock ?? '0',
    );
    _gstRateController = TextEditingController(text: product?.gstRate ?? '0');
    _imageUrlController = TextEditingController(text: product?.imageUrl ?? '');
    _sellingPriceController = TextEditingController(
      text: product?.sellingPrice ?? '',
    );
    _purchasePriceController = TextEditingController(
      text: product?.purchasePrice ?? '',
    );
    _unitController = TextEditingController(text: product?.unit ?? 'piece');
    _categoryId = product?.categoryId;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _barcodeController.dispose();
    _productCodeController.dispose();
    _brandController.dispose();
    _mrpController.dispose();
    _minimumStockController.dispose();
    _openingStockController.dispose();
    _gstRateController.dispose();
    _imageUrlController.dispose();
    _sellingPriceController.dispose();
    _purchasePriceController.dispose();
    _unitController.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      ProductEditorResult.values(<String, Object?>{
        'name': _nameController.text.trim(),
        'product_code': _productCodeController.text.trim().isEmpty
            ? null
            : _productCodeController.text.trim(),
        'brand': _brandController.text.trim().isEmpty
            ? null
            : _brandController.text.trim(),
        'category_id': _categoryId,
        'barcode': _barcodeController.text.trim().isEmpty
            ? null
            : _barcodeController.text.trim(),
        'selling_price': _sellingPriceController.text.trim(),
        'purchase_price': _purchasePriceController.text.trim().isEmpty
            ? null
            : _purchasePriceController.text.trim(),
        'mrp': _mrpController.text.trim().isEmpty
            ? null
            : _mrpController.text.trim(),
        'minimum_stock_level': _minimumStockController.text.trim().isEmpty
            ? '0'
            : _minimumStockController.text.trim(),
        'opening_stock': _openingStockController.text.trim().isEmpty
            ? '0'
            : _openingStockController.text.trim(),
        'gst_rate': _gstRateController.text.trim().isEmpty
            ? '0'
            : _gstRateController.text.trim(),
        'image_url': _imageUrlController.text.trim().isEmpty
            ? null
            : _imageUrlController.text.trim(),
        'unit': _unitController.text.trim(),
      }),
    );
  }

  Future<void> _scanBarcode() async {
    final barcode = await showBarcodeScanner(context);
    if (barcode == null || barcode.isEmpty || !mounted) return;

    try {
      final existing = await ref
          .read(catalogueRepositoryProvider)
          .getProductByBarcode(barcode, includeInactive: true);
      if (!mounted) return;
      if (existing.id != widget.product?.id) {
        final shouldEdit = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Barcode already registered'),
            content: Text('$barcode belongs to ${existing.name} in this shop.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context, false),
                child: const Text('Keep editing'),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(context, true),
                child: const Text('Edit existing product'),
              ),
            ],
          ),
        );
        if (shouldEdit == true && mounted) {
          Navigator.pop(context, ProductEditorResult.existing(existing));
        }
        return;
      }
      setState(() => _barcodeController.text = barcode);
    } on Object catch (error) {
      if (!mounted) return;
      if (error is ApiException && error.statusCode == 404) {
        setState(() => _barcodeController.text = barcode);
        return;
      }
      await showDialog<void>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Could not check barcode'),
          content: Text(_errorText(error)),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.product == null ? 'New product' : 'Edit product'),
      content: SizedBox(
        width: 480,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _field(
                  _nameController,
                  'Product name',
                  maxLength: 150,
                  requiredField: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _productCodeController,
                        'Product code',
                        maxLength: 64,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _field(_brandController, 'Brand', maxLength: 100),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                DropdownButtonFormField<int?>(
                  initialValue: _categoryId,
                  isExpanded: true,
                  decoration: const InputDecoration(labelText: 'Category'),
                  items: [
                    const DropdownMenuItem<int?>(
                      value: null,
                      child: Text('No category'),
                    ),
                    ...widget.categories.map(
                      (category) => DropdownMenuItem<int?>(
                        value: category.id,
                        child: Text(category.name),
                      ),
                    ),
                  ],
                  onChanged: (value) => setState(() => _categoryId = value),
                ),
                const SizedBox(height: AppSpacing.sm),
                _field(
                  _barcodeController,
                  'Barcode (optional)',
                  maxLength: 100,
                  suffix: IconButton(
                    tooltip: 'Scan barcode',
                    onPressed: _scanBarcode,
                    icon: const Icon(Icons.qr_code_scanner_outlined),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                _field(
                  _sellingPriceController,
                  'Selling price',
                  requiredField: true,
                  decimal: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                _field(
                  _purchasePriceController,
                  'Purchase price (optional)',
                  decimal: true,
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _field(_mrpController, 'MRP', decimal: true),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _field(
                        _gstRateController,
                        'GST rate %',
                        decimal: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: [
                    Expanded(
                      child: _field(
                        _openingStockController,
                        'Opening stock',
                        decimal: true,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _field(
                        _minimumStockController,
                        'Minimum stock',
                        decimal: true,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                _field(
                  _imageUrlController,
                  'Image URL (optional)',
                  maxLength: 2048,
                ),
                const SizedBox(height: AppSpacing.sm),
                _field(
                  _unitController,
                  'Unit',
                  maxLength: 30,
                  requiredField: true,
                ),
              ],
            ),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save')),
      ],
    );
  }

  Widget _field(
    TextEditingController controller,
    String label, {
    int? maxLength,
    bool requiredField = false,
    bool decimal = false,
    Widget? suffix,
  }) {
    return TextFormField(
      controller: controller,
      maxLength: maxLength,
      keyboardType: decimal
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      decoration: InputDecoration(labelText: label, suffixIcon: suffix),
      validator: (value) {
        final text = value?.trim() ?? '';
        if (requiredField && text.isEmpty) return 'This field is required';
        if (decimal &&
            text.isNotEmpty &&
            !RegExp(r'^\d{1,10}(\.\d{1,2})?$').hasMatch(text)) {
          return 'Use a non-negative amount with up to 2 decimals';
        }
        return null;
      },
    );
  }
}

class _ProductEmptyPanel extends StatelessWidget {
  const _ProductEmptyPanel();

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: const Card(
      child: Padding(
        padding: EdgeInsets.all(AppSpacing.xl),
        child: Column(
          children: [
            ExcludeSemantics(
              child: Icon(
                Icons.inventory_2_outlined,
                size: 40,
                color: AppColors.secondaryText,
              ),
            ),
            SizedBox(height: AppSpacing.sm),
            Text(
              'No products match this view. Add a product or adjust filters.',
            ),
          ],
        ),
      ),
    ),
  );
}

class _ProductErrorPanel extends StatelessWidget {
  const _ProductErrorPanel({required this.message, required this.onRetry});

  final String message;
  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) => Semantics(
    liveRegion: true,
    child: Card(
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
    ),
  );
}

String _errorText(Object error) => error is ApiException
    ? error.message
    : 'Could not load products. Please try again.';
