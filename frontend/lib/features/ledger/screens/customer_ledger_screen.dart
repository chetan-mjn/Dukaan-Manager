import 'package:flutter/material.dart';

import '../../customers/models/customer.dart';
import '../../customers/repositories/customer_repository.dart';
import '../../payments/repositories/payment_repository.dart';
import '../../payments/screens/customer_payment_screen.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../models/ledger_entry.dart';
import '../repositories/ledger_repository.dart';

/// Displays chronological customer credit entries and repayments with a
/// running balance. Financial entries cannot be deleted from this screen.
class CustomerLedgerScreen extends StatefulWidget {
  const CustomerLedgerScreen({
    super.key,
    required this.customerId,
    this.initialCustomer,
    this.ledgerRepository,
    this.customerRepository,
    this.paymentRepository,
  });

  final String customerId;
  final Customer? initialCustomer;
  final LedgerRepository? ledgerRepository;
  final CustomerRepository? customerRepository;
  final PaymentRepository? paymentRepository;

  @override
  State<CustomerLedgerScreen> createState() => _CustomerLedgerScreenState();
}

class _CustomerLedgerScreenState extends State<CustomerLedgerScreen> {
  late final LedgerRepository _ledgerRepository;
  late final CustomerRepository _customerRepository;

  Customer? _customer;
  List<LedgerEntry> _entries = const [];
  DateTimeRange? _dateRange;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _ledgerRepository = widget.ledgerRepository ?? createLedgerRepository();
    _customerRepository =
        widget.customerRepository ?? createCustomerRepository();
    _customer = widget.initialCustomer;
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
        _customerRepository.getCustomerById(widget.customerId),
        _ledgerRepository.getCustomerLedger(widget.customerId),
      ]);
      if (!mounted) return;
      setState(() {
        _customer = results[0] as Customer;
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
            : 'Could not load customer ledger.';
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

  List<LedgerEntry> get _visibleEntries {
    final range = _dateRange;
    if (range == null) return _entries;
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final endExclusive =
        DateTime(range.end.year, range.end.month, range.end.day + 1);
    return _entries
        .where(
          (e) =>
              !e.entryDate.isBefore(start) &&
              e.entryDate.isBefore(endExclusive),
        )
        .toList();
  }

  Future<void> _openReceivePayment() async {
    final result = await Navigator.of(context).push<CustomerPaymentResult>(
      MaterialPageRoute(
        builder: (_) => CustomerPaymentScreen(
          initialCustomer: _customer,
          customerRepository: _customerRepository,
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
    final customer = _customer;
    return Scaffold(
      appBar: AppBar(
        title: Text(
          customer == null ? 'Customer Ledger' : '${customer.name} Ledger',
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            tooltip: 'Filter by date range',
            onPressed: _pickDateRange,
          ),
        ],
      ),
      floatingActionButton: customer == null
          ? null
          : FloatingActionButton.extended(
              backgroundColor: Colors.green.shade700,
              foregroundColor: Colors.white,
              onPressed: _openReceivePayment,
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Receive Payment'),
            ),
      body: _buildBody(customer),
    );
  }

  Widget _buildBody(Customer? customer) {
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

    final visible = _visibleEntries;
    final outstanding = customer?.currentOutstandingPaise ?? 0;

    return Column(
      children: [
        if (customer != null)
          Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            margin: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Current Outstanding'),
                      const SizedBox(height: 4),
                      Text(
                        Money.formatPaise(outstanding),
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                              fontWeight: FontWeight.bold,
                              color: outstanding > 0
                                  ? Colors.red.shade700
                                  : Colors.green.shade700,
                            ),
                      ),
                    ],
                  ),
                  OutstandingBadge(
                    amountPaise: outstanding,
                    isOverdue: customer.overdueAmountPaise > 0,
                  ),
                ],
              ),
            ),
          ),
        if (_dateRange != null)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
            child: Row(
              children: [
                Chip(
                  avatar: const Icon(Icons.date_range, size: 16),
                  label: Text(
                    '${_formatDate(_dateRange!.start)} - ${_formatDate(_dateRange!.end)}',
                  ),
                ),
                const SizedBox(width: 8),
                TextButton(
                  onPressed: () => setState(() => _dateRange = null),
                  child: const Text('Clear filter'),
                ),
              ],
            ),
          ),
        Expanded(
          child: visible.isEmpty
              ? const EmptyStateView(
                  title: 'No ledger entries found',
                  subtitle: 'Credit sales and repayments will appear here.',
                  icon: Icons.receipt_long_outlined,
                )
              : RefreshIndicator(
                  onRefresh: _loadLedger,
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
                    itemCount: visible.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final entry = visible[index];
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
