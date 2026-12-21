import 'package:flutter/material.dart';

import '../../payments/repositories/payment_repository.dart';
import '../../payments/screens/supplier_payment_screen.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../suppliers/models/supplier.dart';
import '../../suppliers/repositories/supplier_repository.dart';
import '../models/ledger_entry.dart';
import '../repositories/ledger_repository.dart';

/// Displays chronological supplier purchases and payments with running balance
/// and supplier outstanding summary. Financial entries cannot be deleted.
class SupplierLedgerScreen extends StatefulWidget {
  const SupplierLedgerScreen({
    super.key,
    required this.supplierId,
    this.initialSupplier,
    this.ledgerRepository,
    this.supplierRepository,
    this.paymentRepository,
  });

  final String supplierId;
  final Supplier? initialSupplier;
  final LedgerRepository? ledgerRepository;
  final SupplierRepository? supplierRepository;
  final PaymentRepository? paymentRepository;

  @override
  State<SupplierLedgerScreen> createState() => _SupplierLedgerScreenState();
}

class _SupplierLedgerScreenState extends State<SupplierLedgerScreen> {
  late final LedgerRepository _ledgerRepository;
  late final SupplierRepository _supplierRepository;

  Supplier? _supplier;
  List<LedgerEntry> _entries = const [];
  DateTimeRange? _dateRange;
  bool _paymentsOnly = false;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _ledgerRepository = widget.ledgerRepository ?? createLedgerRepository();
    _supplierRepository =
        widget.supplierRepository ?? createSupplierRepository();
    _supplier = widget.initialSupplier;
    _loadLedger();
  }

  Future<void> _loadLedger() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });

    try {
      final results = await Future.wait([
        _supplierRepository.getSupplierById(widget.supplierId),
        _ledgerRepository.getSupplierLedger(widget.supplierId),
      ]);
      if (!mounted) return;
      setState(() {
        _supplier = results[0] as Supplier;
        _entries = results[1] as List<LedgerEntry>;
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
            : 'Could not load supplier ledger.';
        _loading = false;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime.now(),
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  Future<void> _openMakePayment() async {
    final result = await Navigator.of(context).push<SupplierPaymentResult>(
      MaterialPageRoute(
        builder: (_) => SupplierPaymentScreen(
          initialSupplier: _supplier,
          supplierRepository: _supplierRepository,
          paymentRepository: widget.paymentRepository,
        ),
      ),
    );
    if (result != null) {
      await _loadLedger();
    }
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final supplier = _supplier;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          supplier == null ? 'Supplier Ledger' : '${supplier.name} Ledger',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            tooltip: 'Filter by date range',
            onPressed: _pickDateRange,
          ),
        ],
      ),
      floatingActionButton: supplier == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              onPressed: _openMakePayment,
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Make Payment'),
            ),
      body: _buildBody(supplier),
    );
  }

  Widget _buildBody(Supplier? supplier) {
    if (_loading && _entries.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        isNetworkError: _isNetworkError,
        onRetry: _loadLedger,
      );
    }

    var visibleEntries = _paymentsOnly
        ? _entries
            .where((e) => e.entryType == LedgerEntryType.supplierPayment)
            .toList()
        : _entries;

    if (_dateRange != null) {
      final start = DateTime(
        _dateRange!.start.year,
        _dateRange!.start.month,
        _dateRange!.start.day,
      );
      final endExclusive = DateTime(
        _dateRange!.end.year,
        _dateRange!.end.month,
        _dateRange!.end.day + 1,
      );
      visibleEntries = visibleEntries
          .where(
            (e) =>
                !e.entryDate.isBefore(start) &&
                e.entryDate.isBefore(endExclusive),
          )
          .toList();
    }

    final outstanding = supplier?.currentOutstandingPaise ?? 0;

    return Column(
      children: [
        if (supplier != null)
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Current Outstanding'),
                          const SizedBox(height: 4),
                          Text(
                            Money.formatPaise(outstanding),
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  fontWeight: FontWeight.bold,
                                  color: outstanding > 0
                                      ? Colors.red.shade700
                                      : Colors.green.shade700,
                                ),
                          ),
                        ],
                      ),
                      OutstandingBadge(amountPaise: outstanding),
                    ],
                  ),
                  const Divider(height: 20),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'Purchases: ${Money.formatPaise(supplier.totalPurchasesPaise)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                            ),
                      ),
                      Text(
                        'Paid: ${Money.formatPaise(supplier.totalPaymentsMadePaise)}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              fontWeight: FontWeight.w600,
                              color: Colors.green.shade700,
                            ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Wrap(
            spacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              ChoiceChip(
                label: const Text('All Ledger'),
                selected: !_paymentsOnly,
                onSelected: (_) => setState(() => _paymentsOnly = false),
              ),
              ChoiceChip(
                label: const Text('Payments Only'),
                selected: _paymentsOnly,
                onSelected: (_) => setState(() => _paymentsOnly = true),
              ),
              if (_dateRange != null)
                TextButton(
                  onPressed: () => setState(() => _dateRange = null),
                  child: const Text('Clear filter'),
                ),
            ],
          ),
        ),
        Expanded(
          child: visibleEntries.isEmpty
              ? EmptyStateView(
                  title: _paymentsOnly
                      ? 'No payments recorded yet'
                      : 'No ledger entries found',
                  subtitle: 'Purchases and payments will appear here.',
                  icon: Icons.receipt_long_outlined,
                )
              : RefreshIndicator(
                  onRefresh: _loadLedger,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: visibleEntries.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = visibleEntries[index];
                      final isDebit = entry.debitPaise > 0;
                      final amountPaise =
                          isDebit ? entry.debitPaise : entry.creditPaise;
                      final subtitleParts = <String>[
                        _formatDate(entry.entryDate),
                        if (entry.paymentMode != null) entry.paymentMode!.label,
                        if (entry.referenceNumber != null)
                          entry.referenceNumber!,
                        if (entry.description != null) entry.description!,
                      ];

                      return Card(
                        elevation: 1,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: ListTile(
                          minVerticalPadding: 10,
                          leading: CircleAvatar(
                            backgroundColor: isDebit
                                ? Colors.red.shade50
                                : Colors.green.shade50,
                            child: Icon(
                              isDebit
                                  ? Icons.receipt_long_outlined
                                  : Icons.payments_outlined,
                              color: isDebit
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                            ),
                          ),
                          title: Text(
                            entry.entryType.label,
                            style: const TextStyle(fontWeight: FontWeight.w600),
                          ),
                          subtitle: Text(subtitleParts.join(' • ')),
                          trailing: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              Text(
                                '${isDebit ? '+' : '-'}${Money.formatPaise(amountPaise)}',
                                textAlign: TextAlign.right,
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: isDebit
                                      ? Colors.red.shade700
                                      : Colors.green.shade700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                'Bal: ${Money.formatPaise(entry.runningBalancePaise)}',
                                textAlign: TextAlign.right,
                                style: Theme.of(context).textTheme.bodySmall,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}
