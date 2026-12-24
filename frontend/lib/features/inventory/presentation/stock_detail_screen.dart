import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/auth/unauthorized_session_handler.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/design/app_spacing.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_exception.dart';
import '../../../core/widgets/stitch_components.dart';

class StockDetailScreen extends ConsumerStatefulWidget {
  const StockDetailScreen({required this.productId, super.key});

  final int productId;

  @override
  ConsumerState<StockDetailScreen> createState() => _StockDetailScreenState();
}

class _StockDetailScreenState extends ConsumerState<StockDetailScreen> {
  Map<String, dynamic>? _stock;
  List<Map<String, dynamic>> _movements = const [];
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
      final stockResponse = await client.get(
        '/api/v1/stock',
        queryParameters: const {'offset': 0, 'limit': 100},
      );
      final stockData = _object(stockResponse.data);
      final items = stockData['items'];
      if (items is! List) throw const FormatException('Invalid stock response');
      for (final item in items) {
        final map = _object(item);
        if (map['product_id'] == widget.productId) {
          _stock = map;
          break;
        }
      }
      final movementResponse = await client.get(
        '/api/v1/stock/products/${widget.productId}/movements',
        queryParameters: const {'offset': 0, 'limit': 50},
      );
      final movementData = _object(movementResponse.data);
      final movementItems = movementData['items'];
      if (movementItems is! List) {
        throw const FormatException('Invalid movement response');
      }
      _movements = [
        for (final item in movementItems)
          _object(item),
      ];
      if (_stock == null) throw const FormatException('Product not found');
    } on DioException catch (error) {
      final exception = ApiException.fromDio(error);
      handleUnauthorizedSession(ref, exception);
      _error = exception.message;
    } on Object catch (error) {
      _error =
          error is ApiException ? error.message : 'Could not load stock detail.';
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _adjust() async {
    final values = await showDialog<Map<String, Object?>>(
      context: context,
      builder: (context) => const _StockAdjustmentEditor(),
    );
    if (values == null) return;
    try {
      await ref.read(apiClientProvider).post(
        '/api/v1/stock/products/${widget.productId}/adjustments',
        data: values,
      );
      await _load();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Stock adjustment recorded')),
      );
    } on DioException catch (error) {
      final exception = ApiException.fromDio(error);
      handleUnauthorizedSession(ref, exception);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(exception.message)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final name = _stock?['product_name']?.toString() ?? 'Stock detail';
    return Scaffold(
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            )
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                padding: EdgeInsets.all(wide ? AppSpacing.xl : AppSpacing.lg),
                children: [
                  StitchPageHeader(
                    title: name,
                    leading: IconButton(
                      tooltip: 'Back',
                      onPressed: () => context.pop(),
                      icon: const Icon(Icons.arrow_back),
                    ),
                    trailing: FilledButton.icon(
                      onPressed: _adjust,
                      icon: const Icon(Icons.tune),
                      label: const Text('Adjust stock'),
                    ),
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  if (_error != null)
                    StitchSurface(
                      child: Column(
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          TextButton(
                            onPressed: _load,
                            child: const Text('Try again'),
                          ),
                        ],
                      ),
                    )
                  else if (_stock != null) ...[
                    StitchSurface(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: AppSpacing.sm,
                            runSpacing: AppSpacing.sm,
                            children: [
                              StitchStatusBadge(
                                label: (_stock!['is_low_stock'] as bool? ?? false)
                                    ? 'Low stock'
                                    : 'In stock',
                                tone: (_stock!['is_low_stock'] as bool? ?? false)
                                    ? StitchStatusTone.warning
                                    : StitchStatusTone.positive,
                                icon: (_stock!['is_low_stock'] as bool? ?? false)
                                    ? Icons.warning_amber_outlined
                                    : Icons.check_circle_outline,
                              ),
                            ],
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            '${_stock!['balance_stock']} ${_stock!['unit']}',
                            style: Theme.of(context).textTheme.headlineMedium,
                          ),
                          const SizedBox(height: AppSpacing.md),
                          Text(
                            'Opening ${_stock!['opening_stock']}  •  '
                            'Purchased ${_stock!['total_purchase_qty']}  •  '
                            'Sold ${_stock!['total_sale_qty']}  •  '
                            'Adjustments ${_stock!['adjustment_qty']}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                          const SizedBox(height: AppSpacing.sm),
                          Text(
                            'Minimum level: ${_stock!['minimum_stock_level']} ${_stock!['unit']}',
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    StitchSectionHeader(title: 'Movement history'),
                    const SizedBox(height: AppSpacing.sm),
                    if (_movements.isEmpty)
                      const StitchSurface(
                        child: Text(
                          'No stock movements recorded.',
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      StitchSurface(
                        padding: EdgeInsets.zero,
                        child: Column(
                          children: [
                            for (final movement in _movements)
                              ListTile(
                                leading: Icon(
                                  (movement['quantity_delta']?.toString()
                                              .startsWith('-') ??
                                          false)
                                      ? Icons.remove_circle_outline
                                      : Icons.add_circle_outline,
                                  color: (movement['quantity_delta']?.toString()
                                              .startsWith('-') ??
                                          false)
                                      ? AppColors.error
                                      : AppColors.primary,
                                ),
                                title: Text(
                                  movement['movement_type']?.toString() ??
                                      'Movement',
                                ),
                                subtitle: Text(
                                  movement['reason']?.toString() ??
                                      movement['created_at']?.toString() ??
                                      '',
                                ),
                                trailing: Text(
                                  movement['quantity_delta']?.toString() ?? '0',
                                  style: Theme.of(context)
                                      .textTheme
                                      .titleMedium,
                                ),
                              ),
                          ],
                        ),
                      ),
                  ],
                ],
              ),
            ),
    );
  }
}

class _StockAdjustmentEditor extends StatefulWidget {
  const _StockAdjustmentEditor();

  @override
  State<_StockAdjustmentEditor> createState() =>
      _StockAdjustmentEditorState();
}

class _StockAdjustmentEditorState extends State<_StockAdjustmentEditor> {
  final _formKey = GlobalKey<FormState>();
  final _delta = TextEditingController();
  final _reason = TextEditingController();

  @override
  void dispose() {
    _delta.dispose();
    _reason.dispose();
    super.dispose();
  }

  void _submit() {
    if (!_formKey.currentState!.validate()) return;
    Navigator.pop(context, <String, Object?>{
      'quantity_delta': _delta.text.trim(),
      'reason': _reason.text.trim(),
    });
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Adjust stock'),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextFormField(
              controller: _delta,
              keyboardType:
                  const TextInputType.numberWithOptions(decimal: true, signed: true),
              decoration: const InputDecoration(
                labelText: 'Quantity delta',
                hintText: 'Use a negative value to reduce stock',
              ),
              validator: (value) {
                final delta = double.tryParse(value?.trim() ?? '');
                if (delta == null || delta == 0) {
                  return 'Enter a non-zero quantity';
                }
                return null;
              },
            ),
            const SizedBox(height: AppSpacing.sm),
            TextFormField(
              controller: _reason,
              maxLength: 255,
              decoration: const InputDecoration(labelText: 'Reason'),
              validator: (value) =>
                  value == null || value.trim().length < 3
                  ? 'Enter at least 3 characters'
                  : null,
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(onPressed: _submit, child: const Text('Save adjustment')),
      ],
    );
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) return value.cast<String, dynamic>();
  throw const FormatException('Invalid response object');
}
