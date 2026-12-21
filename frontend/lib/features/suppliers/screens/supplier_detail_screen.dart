import 'package:flutter/material.dart';

import '../../ledger/screens/supplier_ledger_screen.dart';
import '../../payments/screens/supplier_payment_screen.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../shared/widgets/party_avatar.dart';
import '../models/supplier.dart';
import '../repositories/supplier_repository.dart';
import 'supplier_form_screen.dart';

/// Displays supplier summary metrics and quick links to Make Payment and
/// View Ledger.
class SupplierDetailScreen extends StatefulWidget {
  const SupplierDetailScreen({
    super.key,
    required this.supplierId,
    this.initialSupplier,
    this.repository,
    this.onMakePayment,
    this.onViewLedger,
  });

  final String supplierId;
  final Supplier? initialSupplier;
  final SupplierRepository? repository;
  final void Function(Supplier supplier)? onMakePayment;
  final void Function(Supplier supplier)? onViewLedger;

  @override
  State<SupplierDetailScreen> createState() => _SupplierDetailScreenState();
}

class _SupplierDetailScreenState extends State<SupplierDetailScreen> {
  late final SupplierRepository _repository;
  Supplier? _supplier;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createSupplierRepository();
    _supplier = widget.initialSupplier;
    _loadSupplier();
  }

  Future<void> _loadSupplier() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });

    try {
      final fresh = await _repository.getSupplierById(widget.supplierId);
      if (!mounted) return;
      setState(() {
        _supplier = fresh;
        _loading = false;
      });
    } catch (error) {
      if (!mounted) return;
      final lower = error.toString().toLowerCase();
      final isNet = lower.contains('socketexception') ||
          lower.contains('network') ||
          lower.contains('connection');
      setState(() {
        _isNetworkError = isNet;
        _errorMessage = isNet
            ? 'No internet connection. Please check your network and retry.'
            : 'Could not load supplier details.';
        _loading = false;
      });
    }
  }

  Future<void> _editSupplier(Supplier supplier) async {
    final updated = await Navigator.of(context).push<Supplier>(
      MaterialPageRoute(
        builder: (_) => SupplierFormScreen(
          supplier: supplier,
          repository: _repository,
        ),
      ),
    );
    if (updated != null) {
      await _loadSupplier();
    }
  }

  Future<void> _confirmDeactivate(Supplier supplier) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate Supplier?'),
        content: Text(
          'Hide ${supplier.name} from active lists? Their purchase and payment history will be kept safely.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;
    try {
      await _repository.updateSupplier(supplier.copyWith(isActive: false));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${supplier.name} deactivated')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not deactivate supplier: $error')),
      );
    }
  }

  String _formatDate(DateTime? date) {
    if (date == null) return 'No transactions yet';
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final supplier = _supplier;

    return Scaffold(
      appBar: AppBar(
        title: Text(supplier?.name ?? 'Supplier Details'),
        actions: [
          if (supplier != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Supplier',
              onPressed: () => _editSupplier(supplier),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'deactivate') {
                  _confirmDeactivate(supplier);
                }
              },
              itemBuilder: (context) => const [
                PopupMenuItem(
                  value: 'deactivate',
                  child: Text('Deactivate'),
                ),
              ],
            ),
          ],
        ],
      ),
      body: _buildBody(supplier),
    );
  }

  Widget _buildBody(Supplier? supplier) {
    if (_loading && supplier == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && supplier == null) {
      return ErrorStateView(
        message: _errorMessage!,
        isNetworkError: _isNetworkError,
        onRetry: _loadSupplier,
      );
    }
    if (supplier == null) {
      return const ErrorStateView(message: 'Supplier not found.');
    }

    return RefreshIndicator(
      onRefresh: _loadSupplier,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildHeaderCard(supplier),
          const SizedBox(height: 16),
          Text(
            'Account Summary',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          _buildMetricsCard(supplier),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (widget.onMakePayment != null) {
                  widget.onMakePayment!(supplier);
                } else {
                  final result = await Navigator.of(context)
                      .push<SupplierPaymentResult>(
                    MaterialPageRoute(
                      builder: (_) => SupplierPaymentScreen(
                        initialSupplier: supplier,
                        supplierRepository: _repository,
                      ),
                    ),
                  );
                  if (result != null) {
                    await _loadSupplier();
                  }
                }
              },
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Make Payment'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () async {
                if (widget.onViewLedger != null) {
                  widget.onViewLedger!(supplier);
                } else {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => SupplierLedgerScreen(
                        supplierId: supplier.id,
                        initialSupplier: supplier,
                        supplierRepository: _repository,
                      ),
                    ),
                  );
                  await _loadSupplier();
                }
              },
              icon: const Icon(Icons.receipt_long_outlined),
              label: const Text('View Ledger'),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHeaderCard(Supplier supplier) {
    final isDue = supplier.currentOutstandingPaise > 0;
    final amountColor =
        isDue ? Colors.red.shade700 : Colors.green.shade700;

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                PartyAvatar(name: supplier.name, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        supplier.name,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        supplier.contactPerson == null
                            ? supplier.mobile
                            : '${supplier.contactPerson} • ${supplier.mobile}',
                      ),
                    ],
                  ),
                ),
                OutstandingBadge(
                  amountPaise: supplier.currentOutstandingPaise,
                  compact: true,
                ),
              ],
            ),
            const Divider(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Current Outstanding'),
                Text(
                  Money.formatPaise(supplier.currentOutstandingPaise),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: amountColor,
                      ),
                ),
              ],
            ),
            if (supplier.address != null ||
                supplier.gstin != null ||
                supplier.remarks != null) ...[
              const Divider(height: 20),
              if (supplier.address != null)
                Text('Address: ${supplier.address}'),
              if (supplier.gstin != null)
                Text('GSTIN: ${supplier.gstin}'),
              if (supplier.remarks != null)
                Text('Remarks: ${supplier.remarks}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsCard(Supplier supplier) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _metricRow(
              'Total Purchases',
              Money.formatPaise(supplier.totalPurchasesPaise),
              valueColor: Colors.red.shade700,
            ),
            const Divider(),
            _metricRow(
              'Total Paid',
              Money.formatPaise(supplier.totalPaymentsMadePaise),
              valueColor: Colors.green.shade700,
            ),
            const Divider(),
            _metricRow(
              'Last Transaction Date',
              _formatDate(supplier.lastTransactionDate),
              valueColor: Colors.grey.shade800,
            ),
          ],
        ),
      ),
    );
  }

  Widget _metricRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label),
          Text(
            value,
            textAlign: TextAlign.right,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: valueColor,
            ),
          ),
        ],
      ),
    );
  }
}
