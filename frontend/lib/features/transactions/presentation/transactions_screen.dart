import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/barcode_scanner_dialog.dart';
import '../../../core/widgets/stitch_components.dart';
import '../../catalogue/data/catalogue_models.dart';
import '../../catalogue/data/catalogue_repository.dart';
import '../../catalogue/presentation/products_screen.dart'
    show ProductEditorDialog, ProductEditorResult;
import '../data/transaction_models.dart';
import '../data/transaction_repository.dart';

class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({required this.kind, super.key});

  final TransactionKind kind;

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  List<Product> _products = const [];
  List<ShopTransaction> _transactions = const [];
  Map<int, String> _stockByProduct = const {};
  int _total = 0;
  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _isSaving = false;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });
    try {
      final results = await Future.wait<Object>([
        ref
            .read(transactionRepositoryProvider)
            .listTransactions(widget.kind, limit: 50),
        _loadAllProducts(),
        widget.kind == TransactionKind.sale
            ? _loadAllStock()
            : Future<Map<int, String>>.value(const {}),
      ]);
      if (!mounted) return;
      final page = results[0] as TransactionPage;
      setState(() {
        _transactions = page.items;
        _total = page.total;
        _products = results[1] as List<Product>;
        _stockByProduct = results[2] as Map<int, String>;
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

  Future<List<Product>> _loadAllProducts() async {
    final repository = ref.read(catalogueRepositoryProvider);
    final firstPage = await repository.listProducts(limit: 100, isActive: true);
    final products = [...firstPage.items];
    while (products.length < firstPage.total) {
      final page = await repository.listProducts(
        offset: products.length,
        limit: 100,
        isActive: true,
      );
      if (page.items.isEmpty) break;
      products.addAll(page.items);
    }
    return products;
  }

  Future<Map<int, String>> _loadAllStock() async {
    final repository = ref.read(transactionRepositoryProvider);
    final firstPage = await repository.listStock();
    final stock = {
      for (final item in firstPage.items) item.productId: item.balanceStock,
    };
    var offset = firstPage.items.length;
    while (offset < firstPage.total) {
      final page = await repository.listStock(offset: offset);
      if (page.items.isEmpty) break;
      stock.addAll({
        for (final item in page.items) item.productId: item.balanceStock,
      });
      offset += page.items.length;
    }
    return stock;
  }

  Future<void> _loadMore() async {
    if (_isLoadingMore || _transactions.length >= _total) return;
    setState(() => _isLoadingMore = true);
    try {
      final page = await ref
          .read(transactionRepositoryProvider)
          .listTransactions(
            widget.kind,
            offset: _transactions.length,
            limit: 50,
          );
      if (mounted) {
        setState(() => _transactions = [..._transactions, ...page.items]);
      }
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isLoadingMore = false);
    }
  }

  Future<void> _createTransaction() async {
    final draft = await showDialog<_TransactionDraft>(
      context: context,
      builder: (context) => _TransactionEditorDialog(
        kind: widget.kind,
        products: _products,
        stockByProduct: _stockByProduct,
      ),
    );
    if (draft == null) return;
    setState(() => _isSaving = true);
    try {
      await ref
          .read(transactionRepositoryProvider)
          .createTransaction(
            widget.kind,
            party: draft.party,
            date: draft.date,
            lines: draft.lines,
          );
      await _load();
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _addLine(ShopTransaction transaction) async {
    final draft = await _editLine();
    if (draft == null) return;
    await _saveLine(
      () => ref
          .read(transactionRepositoryProvider)
          .addLine(widget.kind, transaction.id, draft),
    );
  }

  Future<void> _editHeader(ShopTransaction transaction) async {
    final draft = await showDialog<_TransactionHeaderDraft>(
      context: context,
      builder: (context) => _TransactionHeaderEditorDialog(
        kind: widget.kind,
        transaction: transaction,
      ),
    );
    if (draft == null) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(transactionRepositoryProvider)
          .updateTransaction(
            widget.kind,
            transaction.id,
            party: draft.party,
            date: draft.date,
          );
      _replaceTransaction(updated);
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _downloadPdf(ShopTransaction transaction) async {
    if (widget.kind != TransactionKind.sale ||
        transaction.cancelledAt != null) {
      return;
    }
    setState(() => _isSaving = true);
    try {
      final bytes = await ref
          .read(transactionRepositoryProvider)
          .downloadSaleBill(transaction.id);
      final directory = await getTemporaryDirectory();
      final filename = 'bill-${transaction.billNumber ?? transaction.id}.pdf';
      final file = File('${directory.path}/$filename');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          text: 'Dukaan Manager bill',
          files: [XFile(file.path, mimeType: 'application/pdf')],
        ),
      );
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _cancelTransaction(ShopTransaction transaction) async {
    final reason = await showDialog<String?>(
      context: context,
      builder: (context) {
        final controller = TextEditingController();
        return AlertDialog(
          title: Text('Void ${widget.kind.singularTitle.toLowerCase()}?'),
          content: TextField(
            controller: controller,
            maxLength: 255,
            decoration: const InputDecoration(labelText: 'Reason (optional)'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Keep'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, controller.text),
              child: const Text('Void'),
            ),
          ],
        );
      },
    );
    if (reason == null) return;
    setState(() => _isSaving = true);
    try {
      final updated = await ref
          .read(transactionRepositoryProvider)
          .cancelTransaction(widget.kind, transaction.id, reason: reason);
      _replaceTransaction(updated);
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _editExistingLine(
    ShopTransaction transaction,
    TransactionLine line,
  ) async {
    final draft = await _editLine(line: line);
    if (draft == null) return;
    await _saveLine(
      () => ref
          .read(transactionRepositoryProvider)
          .updateLine(widget.kind, transaction.id, line.id, draft),
    );
  }

  Future<Map<String, Object?>?> _editLine({TransactionLine? line}) =>
      showDialog<Map<String, Object?>>(
        context: context,
        builder: (context) => _LineEditorDialog(
          kind: widget.kind,
          products: _products,
          stockByProduct: _stockByProduct,
          line: line,
        ),
      );

  Future<void> _saveLine(Future<ShopTransaction> Function() save) async {
    setState(() => _isSaving = true);
    try {
      final updated = await save();
      _replaceTransaction(updated);
      if (widget.kind == TransactionKind.sale) {
        final stock = await _loadAllStock();
        if (mounted) setState(() => _stockByProduct = stock);
      }
    } on Object catch (error) {
      _reportError(error);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _deleteLine(
    ShopTransaction transaction,
    TransactionLine line,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Delete line?'),
        content: const Text('This removes the line from this transaction.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _saveLine(
      () => ref
          .read(transactionRepositoryProvider)
          .deleteLine(widget.kind, transaction.id, line.id),
    );
  }

  void _replaceTransaction(ShopTransaction transaction) {
    setState(() {
      _transactions = [
        for (final item in _transactions)
          if (item.id == transaction.id) transaction else item,
      ];
    });
  }

  void _reportError(Object error) {
    if (!mounted) return;
    handleUnauthorizedSession(ref, error);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(_errorText(error))));
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _isLoading || _isSaving ? null : _createTransaction,
        icon: const Icon(Icons.add),
        label: Text('New ${kind.singularTitle.toLowerCase()}'),
      ),
      body: RefreshIndicator(
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.all(AppSpacing.lg),
          children: [
            StitchPageHeader(
              title: kind.title,
              subtitle: kind == TransactionKind.purchase
                  ? 'Enter purchases and their product lines.'
                  : 'Sales, balances and PDF bills',
              trailing: StitchStatusBadge(
                label: 'API backed',
                tone: StitchStatusTone.positive,
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            if (_isLoading)
              const Padding(
                padding: EdgeInsets.all(AppSpacing.xl),
                child: Center(
                  child: CircularProgressIndicator(color: AppColors.primary),
                ),
              )
            else if (_errorMessage != null)
              _TransactionErrorPanel(message: _errorMessage!, onRetry: _load)
            else if (_transactions.isEmpty)
              _TransactionEmptyPanel(kind: kind)
            else ...[
              Text(
                '$_total ${kind.title.toLowerCase()}',
                style: Theme.of(context).textTheme.labelLarge,
              ),
              const SizedBox(height: AppSpacing.sm),
              for (final transaction in _transactions)
                Padding(
                  padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                  child: _TransactionCard(
                    kind: kind,
                    transaction: transaction,
                    isSaving: _isSaving,
                    onAddLine: () => _addLine(transaction),
                    onEditHeader: () => _editHeader(transaction),
                    onCancel: () => _cancelTransaction(transaction),
                    onPdf: () => _downloadPdf(transaction),
                    onEditLine: (line) => _editExistingLine(transaction, line),
                    onDeleteLine: (line) => _deleteLine(transaction, line),
                  ),
                ),
              if (_transactions.length < _total)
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

class _TransactionCard extends StatelessWidget {
  const _TransactionCard({
    required this.kind,
    required this.transaction,
    required this.isSaving,
    required this.onAddLine,
    required this.onEditHeader,
    required this.onCancel,
    required this.onPdf,
    required this.onEditLine,
    required this.onDeleteLine,
  });

  final TransactionKind kind;
  final ShopTransaction transaction;
  final bool isSaving;
  final VoidCallback onAddLine;
  final VoidCallback onEditHeader;
  final VoidCallback onCancel;
  final VoidCallback onPdf;
  final ValueChanged<TransactionLine> onEditLine;
  final ValueChanged<TransactionLine> onDeleteLine;

  @override
  Widget build(BuildContext context) {
    final party = transaction.party?.trim();
    return Card(
      child: ExpansionTile(
        key: ValueKey('${kind.name}-${transaction.id}'),
        leading: Icon(
          kind == TransactionKind.purchase
              ? Icons.shopping_bag_outlined
              : Icons.point_of_sale_outlined,
        ),
        title: Text(
          transaction.billNumber ??
              (party == null || party.isEmpty
                  ? '${kind.singularTitle} #${transaction.id}'
                  : party),
        ),
        subtitle: Text(
          '${party == null || party.isEmpty ? '${kind.singularTitle} transaction' : party}'
          ' · ${_dateText(transaction.date)}'
          ' · Total: ${transaction.total ?? '—'}'
          '${transaction.cancelledAt == null ? '' : ' · Voided'}'
          '${transaction.balanceDue == null ? '' : ' · Due ${transaction.balanceDue}'}',
        ),
        children: [
          if (transaction.lines.isEmpty)
            const ListTile(title: Text('No line items yet.')),
          for (final line in transaction.lines)
            ListTile(
              title: Text(
                line.productName ??
                    (line.productId == null
                        ? 'No product selected'
                        : 'Product #${line.productId}'),
              ),
              subtitle: Text(
                'Quantity: ${line.quantity ?? '—'} · '
                'Rate: ${line.rate ?? '—'} · '
                'Amount: ${line.amount ?? '—'}'
                '${line.discountPercent == null ? '' : ' · Disc ${line.discountPercent}%'}'
                '${line.taxRate == null ? '' : ' · GST ${line.taxRate}%'}',
              ),
              trailing: PopupMenuButton<String>(
                enabled: !isSaving && transaction.cancelledAt == null,
                tooltip: 'Line actions',
                onSelected: (action) {
                  if (action == 'edit') onEditLine(line);
                  if (action == 'delete') onDeleteLine(line);
                },
                itemBuilder: (context) => const [
                  PopupMenuItem(value: 'edit', child: Text('Edit')),
                  PopupMenuItem(value: 'delete', child: Text('Delete')),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(AppSpacing.md),
            child: Align(
              alignment: Alignment.centerLeft,
              child: Wrap(
                spacing: AppSpacing.sm,
                children: [
                  if (transaction.cancelledAt == null) ...[
                    TextButton.icon(
                      onPressed: isSaving ? null : onEditHeader,
                      icon: const Icon(Icons.edit_outlined),
                      label: const Text('Edit details'),
                    ),
                    TextButton.icon(
                      onPressed: isSaving ? null : onAddLine,
                      icon: const Icon(Icons.add),
                      label: const Text('Add line'),
                    ),
                    if (kind == TransactionKind.sale &&
                        transaction.cancelledAt == null)
                      TextButton.icon(
                        onPressed: isSaving ? null : onPdf,
                        icon: const Icon(Icons.picture_as_pdf_outlined),
                        label: const Text('Bill PDF'),
                      ),
                    TextButton.icon(
                      onPressed:
                          isSaving ||
                              (kind == TransactionKind.sale &&
                                  (transaction.amountReceived != null &&
                                      (double.tryParse(
                                                transaction.amountReceived!,
                                              ) ??
                                              0) >
                                          0))
                          ? null
                          : onCancel,
                      icon: const Icon(Icons.cancel_outlined),
                      label: const Text('Void'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TransactionHeaderEditorDialog extends StatefulWidget {
  const _TransactionHeaderEditorDialog({
    required this.kind,
    required this.transaction,
  });

  final TransactionKind kind;
  final ShopTransaction transaction;

  @override
  State<_TransactionHeaderEditorDialog> createState() =>
      _TransactionHeaderEditorDialogState();
}

class _TransactionHeaderEditorDialogState
    extends State<_TransactionHeaderEditorDialog> {
  late final TextEditingController _partyController;
  late DateTime? _date;

  @override
  void initState() {
    super.initState();
    _partyController = TextEditingController(
      text: widget.transaction.party ?? '',
    );
    _date = widget.transaction.date;
  }

  @override
  void dispose() {
    _partyController.dispose();
    super.dispose();
  }

  void _submit() => Navigator.pop(
    context,
    _TransactionHeaderDraft(
      party: _partyController.text.trim().isEmpty
          ? null
          : _partyController.text.trim(),
      date: _date,
    ),
  );

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date ?? _today(),
      firstDate: DateTime(100),
      lastDate: DateTime(9999, 12, 31),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text('Edit ${widget.kind.singularTitle.toLowerCase()} details'),
    content: SizedBox(
      width: 440,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          TextField(
            controller: _partyController,
            maxLength: 255,
            decoration: InputDecoration(labelText: widget.kind.partyLabel),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.calendar_today_outlined),
            title: const Text('Transaction date'),
            subtitle: Text(_dateText(_date)),
            trailing: IconButton(
              tooltip: _date == null ? 'Set date' : 'Clear date',
              onPressed: _date == null
                  ? _pickDate
                  : () => setState(() => _date = null),
              icon: Icon(
                _date == null ? Icons.edit_calendar_outlined : Icons.clear,
              ),
            ),
            onTap: _pickDate,
          ),
        ],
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

class _TransactionEditorDialog extends ConsumerStatefulWidget {
  const _TransactionEditorDialog({
    required this.kind,
    required this.products,
    required this.stockByProduct,
  });

  final TransactionKind kind;
  final List<Product> products;
  final Map<int, String> stockByProduct;

  @override
  ConsumerState<_TransactionEditorDialog> createState() =>
      _TransactionEditorDialogState();
}

class _TransactionEditorDialogState
    extends ConsumerState<_TransactionEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  final _partyController = TextEditingController();
  final List<_LineDraft> _lines = [];
  late final List<Product> _products;
  DateTime? _date = _today();

  @override
  void initState() {
    super.initState();
    _products = [...widget.products];
  }

  @override
  void dispose() {
    _partyController.dispose();
    for (final line in _lines) {
      line.dispose();
    }
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(
      context,
      _TransactionDraft(
        party: _partyController.text.isEmpty ? null : _partyController.text,
        date: _date,
        lines: [
          for (final line in _lines)
            {
              'product_id': line.productId,
              widget.kind.quantityField: line.quantity,
              widget.kind.rateField: line.rate,
            },
        ],
      ),
    );
  }

  void _addLine() => setState(() => _lines.add(_LineDraft()));

  Future<BarcodeScanFeedback> _addScannedBarcode(String barcode) async {
    try {
      final product = await ref
          .read(catalogueRepositoryProvider)
          .getProductByBarcode(barcode);
      if (!mounted) {
        return const BarcodeScanFeedback('Sale form is no longer open.');
      }
      _addProductToSale(product);
      return BarcodeScanFeedback('Added ${product.name} to this sale.');
    } on ApiException catch (error) {
      if (error.statusCode == 404) {
        return BarcodeScanFeedback(
          'Barcode $barcode is not in your shop inventory.',
          isUnknown: true,
        );
      }
      rethrow;
    }
  }

  Future<BarcodeScanFeedback> _registerScannedBarcode(String barcode) async {
    final repository = ref.read(catalogueRepositoryProvider);
    Product? existing;
    try {
      existing = await repository.getProductByBarcode(
        barcode,
        includeInactive: true,
      );
    } on ApiException catch (error) {
      if (error.statusCode != 404) rethrow;
    }
    if (!mounted) {
      return const BarcodeScanFeedback('Sale form is no longer open.');
    }
    if (existing != null) {
      if (existing.isActive) {
        _upsertSaleProduct(existing);
        _addProductToSale(existing);
        return BarcodeScanFeedback('Added ${existing.name} to this sale.');
      }
    }

    final categories = await repository.listCategories();
    if (!mounted) {
      return const BarcodeScanFeedback('Sale form is no longer open.');
    }
    if (existing != null) {
      final product = await _editScannedProduct(
        repository,
        categories,
        existing,
        reactivate: true,
      );
      if (product == null || !mounted) {
        return BarcodeScanFeedback(
          'Reactivation cancelled for ${existing.name}.',
          isUnknown: true,
        );
      }
      _upsertSaleProduct(product);
      _addProductToSale(product);
      return BarcodeScanFeedback(
        'Reactivated and added ${product.name} to this sale.',
      );
    }

    final result = await showDialog<ProductEditorResult>(
      context: context,
      builder: (context) =>
          ProductEditorDialog(categories: categories, initialBarcode: barcode),
    );
    if (result == null || !mounted) {
      return BarcodeScanFeedback(
        'Product registration cancelled for $barcode.',
        isUnknown: true,
      );
    }

    final existingProduct = result.existingProduct;
    final product = existingProduct == null
        ? await repository.createProduct(result.values!)
        : await _editScannedProduct(
            repository,
            categories,
            existingProduct,
            reactivate: !existingProduct.isActive,
          );
    if (product == null || !mounted) {
      return BarcodeScanFeedback(
        'Product registration cancelled for $barcode.',
        isUnknown: true,
      );
    }
    _upsertSaleProduct(product);
    _addProductToSale(product);
    return BarcodeScanFeedback('Registered and added ${product.name}.');
  }

  void _upsertSaleProduct(Product product) {
    final productIndex = _products.indexWhere((item) => item.id == product.id);
    if (productIndex < 0) {
      _products.add(product);
    } else {
      _products[productIndex] = product;
    }
  }

  Future<Product?> _editScannedProduct(
    CatalogueRepository repository,
    List<Category> categories,
    Product existing, {
    bool reactivate = false,
  }) async {
    if (reactivate) {
      final shouldReactivate = await showDialog<bool>(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Product already registered'),
          content: Text(
            '${existing.name} is inactive. Edit and reactivate it to add it '
            'to this sale.',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, true),
              child: const Text('Edit product'),
            ),
          ],
        ),
      );
      if (shouldReactivate != true || !mounted) return null;
    }

    final result = await showDialog<ProductEditorResult>(
      context: context,
      builder: (context) =>
          ProductEditorDialog(categories: categories, product: existing),
    );
    if (result?.values == null) return null;
    final values = Map<String, Object?>.from(result!.values!);
    if (reactivate) values['is_active'] = true;
    return repository.updateProduct(existing.id, values);
  }

  void _addProductToSale(Product product) {
    final index = _lines.indexWhere((line) => line.productId == product.id);
    if (index >= 0) {
      final line = _lines[index];
      final quantity = (line.quantity ?? 0) + 1;
      line.quantity = quantity;
      line.quantityController.value = TextEditingValue(
        text: quantity.toString(),
        selection: TextSelection.collapsed(offset: quantity.toString().length),
      );
    } else {
      _lines.add(
        _LineDraft(
          productId: product.id,
          productName: product.name,
          quantity: 1,
          rate: num.tryParse(product.sellingPrice),
        ),
      );
    }
    setState(() {});
  }

  void _removeLine(int index) {
    final line = _lines.removeAt(index);
    line.dispose();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final amounts = _lines.map((line) => line.amount).whereType<num>().toList();
    final total = amounts.isEmpty
        ? null
        : amounts.fold<num>(0, (sum, amount) => sum + amount);
    final width = MediaQuery.sizeOf(context).width;
    return AlertDialog(
      title: Text('New ${widget.kind.singularTitle.toLowerCase()}'),
      content: SizedBox(
        width: width < 608 ? width - 48 : 560,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: _partyController,
                  maxLength: 255,
                  decoration: InputDecoration(
                    labelText: widget.kind.partyLabel,
                  ),
                ),
                _dateField(),
                const SizedBox(height: AppSpacing.sm),
                for (var index = 0; index < _lines.length; index++)
                  _LineFields(
                    key: ObjectKey(_lines[index]),
                    kind: widget.kind,
                    products: _products,
                    stockByProduct: widget.stockByProduct,
                    draft: _lines[index],
                    onChanged: () => setState(() {}),
                    onRemove: () => _removeLine(index),
                  ),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  spacing: AppSpacing.sm,
                  runSpacing: AppSpacing.xs,
                  children: [
                    TextButton.icon(
                      onPressed: _addLine,
                      icon: const Icon(Icons.add),
                      label: const Text('Add product line'),
                    ),
                    if (widget.kind == TransactionKind.sale)
                      OutlinedButton.icon(
                        onPressed: () => showBarcodeScanner(
                          context,
                          onBarcodeDetected: _addScannedBarcode,
                          onUnknownBarcode: _registerScannedBarcode,
                        ),
                        icon: const Icon(Icons.qr_code_scanner_outlined),
                        label: const Text('Scan barcode'),
                      ),
                  ],
                ),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    'Total: ${_previewNumber(total)}',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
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

  Widget _dateField() => ListTile(
    contentPadding: EdgeInsets.zero,
    leading: const Icon(Icons.calendar_today_outlined),
    title: const Text('Transaction date'),
    subtitle: Text(_dateText(_date)),
    trailing: IconButton(
      tooltip: _date == null ? 'Set date' : 'Clear date',
      onPressed: _date == null ? _pickDate : () => setState(() => _date = null),
      icon: Icon(_date == null ? Icons.edit_calendar_outlined : Icons.clear),
    ),
    onTap: _pickDate,
  );

  Future<void> _pickDate() async {
    final initial = _date ?? _today();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(100),
      lastDate: DateTime(9999, 12, 31),
    );
    if (picked != null) {
      setState(() => _date = DateTime(picked.year, picked.month, picked.day));
    }
  }
}

class _LineEditorDialog extends StatefulWidget {
  const _LineEditorDialog({
    required this.kind,
    required this.products,
    required this.stockByProduct,
    this.line,
  });

  final TransactionKind kind;
  final List<Product> products;
  final Map<int, String> stockByProduct;
  final TransactionLine? line;

  @override
  State<_LineEditorDialog> createState() => _LineEditorDialogState();
}

class _LineEditorDialogState extends State<_LineEditorDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _LineDraft _draft;

  @override
  void initState() {
    super.initState();
    final line = widget.line;
    _draft = _LineDraft(
      productId: line?.productId,
      productName: line?.productName,
      quantity: line?.quantity,
      rate: line?.rate,
    );
  }

  @override
  void dispose() {
    _draft.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, Object?>{
      'product_id': _draft.productId,
      widget.kind.quantityField: _draft.quantity,
      widget.kind.rateField: _draft.rate,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      widget.line == null
          ? 'Add ${widget.kind == TransactionKind.sale ? 'sale' : 'purchase'} line'
          : 'Edit line',
    ),
    content: SizedBox(
      width: 480,
      child: Form(
        key: _formKey,
        child: _LineFields(
          kind: widget.kind,
          products: widget.products,
          stockByProduct: widget.stockByProduct,
          draft: _draft,
          onChanged: () => setState(() {}),
          showRemove: false,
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

class _LineFields extends StatelessWidget {
  const _LineFields({
    required this.kind,
    required this.products,
    required this.stockByProduct,
    required this.draft,
    required this.onChanged,
    this.onRemove,
    this.showRemove = true,
    super.key,
  });

  final TransactionKind kind;
  final List<Product> products;
  final Map<int, String> stockByProduct;
  final _LineDraft draft;
  final VoidCallback onChanged;
  final VoidCallback? onRemove;
  final bool showRemove;

  @override
  Widget build(BuildContext context) {
    final currentProduct = _findProduct(draft.productId);
    final hasCurrentProduct = currentProduct != null;
    final amount = draft.amount;
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<int?>(
                    initialValue: draft.productId,
                    isExpanded: true,
                    decoration: const InputDecoration(labelText: 'Product'),
                    items: [
                      const DropdownMenuItem<int?>(
                        value: null,
                        child: Text('No product selected'),
                      ),
                      if (draft.productId != null && !hasCurrentProduct)
                        DropdownMenuItem<int?>(
                          value: draft.productId,
                          child: Text(
                            'Product #${draft.productId}'
                            '${kind == TransactionKind.sale && draft.productName != null ? ' · ${draft.productName}' : ''}',
                          ),
                        ),
                      ...products.map(
                        (product) => DropdownMenuItem<int?>(
                          value: product.id,
                          child: Text(
                            _productLabel(product),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                    ],
                    onChanged: (value) {
                      draft.productId = value;
                      draft.productName = _findProduct(value)?.name;
                      onChanged();
                    },
                  ),
                ),
                if (showRemove)
                  IconButton(
                    tooltip: 'Remove line',
                    onPressed: onRemove,
                    icon: const Icon(Icons.delete_outline),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Row(
              children: [
                Expanded(
                  child: TextFormField(
                    controller: draft.quantityController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Quantity'),
                    validator: _validateDecimal,
                    onChanged: (value) {
                      draft.quantity = num.tryParse(value);
                      onChanged();
                    },
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: TextFormField(
                    controller: draft.rateController,
                    keyboardType: const TextInputType.numberWithOptions(
                      signed: true,
                    ),
                    decoration: const InputDecoration(labelText: 'Rate'),
                    validator: _validateDecimal,
                    onChanged: (value) {
                      draft.rate = num.tryParse(value);
                      onChanged();
                    },
                  ),
                ),
              ],
            ),
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Amount: ${_previewNumber(amount)}',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }

  String _productLabel(Product product) {
    final stock = stockByProduct[product.id];
    if (kind == TransactionKind.sale && stock != null) {
      return '${product.name} · Stock: $stock';
    }
    return product.name;
  }

  Product? _findProduct(int? productId) {
    if (productId == null) return null;
    for (final product in products) {
      if (product.id == productId) return product;
    }
    return null;
  }

  String? _validateDecimal(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return null;
    final parsed = num.tryParse(text);
    if (parsed == null || parsed <= 0) return 'Enter a positive number';
    return null;
  }
}

class _LineDraft {
  _LineDraft({this.productId, this.productName, num? quantity, num? rate})
    : quantity = quantity,
      rate = rate,
      quantityController = TextEditingController(
        text: quantity?.toString() ?? '',
      ),
      rateController = TextEditingController(text: rate?.toString() ?? '');

  int? productId;
  String? productName;
  num? quantity;
  num? rate;
  final TextEditingController quantityController;
  final TextEditingController rateController;

  num? get amount {
    if (quantity == null || rate == null) return null;
    return quantity! * rate!;
  }

  void dispose() {
    quantityController.dispose();
    rateController.dispose();
  }
}

class _TransactionDraft {
  const _TransactionDraft({
    required this.party,
    required this.date,
    required this.lines,
  });

  final String? party;
  final DateTime? date;
  final List<Map<String, Object?>> lines;
}

class _TransactionHeaderDraft {
  const _TransactionHeaderDraft({required this.party, required this.date});

  final String? party;
  final DateTime? date;
}

class _TransactionEmptyPanel extends StatelessWidget {
  const _TransactionEmptyPanel({required this.kind});

  final TransactionKind kind;

  @override
  Widget build(BuildContext context) => Card(
    child: Padding(
      padding: const EdgeInsets.all(AppSpacing.xl),
      child: Column(
        children: [
          Icon(
            kind == TransactionKind.purchase
                ? Icons.shopping_bag_outlined
                : Icons.point_of_sale_outlined,
            size: 40,
            color: AppColors.secondaryText,
          ),
          const SizedBox(height: AppSpacing.sm),
          Text('No ${kind.title.toLowerCase()} yet.'),
        ],
      ),
    ),
  );
}

class _TransactionErrorPanel extends StatelessWidget {
  const _TransactionErrorPanel({required this.message, required this.onRetry});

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

String _previewNumber(num? value) {
  if (value == null) return '—';
  final text = value.toString();
  if (text.endsWith('.0')) return text.substring(0, text.length - 2);
  return text;
}

DateTime _today() {
  final now = DateTime.now();
  return DateTime(now.year, now.month, now.day);
}

String _dateText(DateTime? date) {
  if (date == null) return 'No date';
  final value = date.toLocal();
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}

String _errorText(Object error) => error is ApiException
    ? error.message
    : 'Could not load transactions. Please try again.';
