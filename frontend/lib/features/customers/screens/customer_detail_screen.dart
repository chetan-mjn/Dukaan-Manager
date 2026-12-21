import 'package:flutter/material.dart';

import '../../ledger/screens/customer_ledger_screen.dart';
import '../../payments/screens/customer_payment_screen.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../shared/widgets/party_avatar.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';
import 'customer_form_screen.dart';

/// Displays customer summary metrics, credit-limit utilisation, and quick
/// links to Receive Payment and View Ledger.
class CustomerDetailScreen extends StatefulWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customerId,
    this.initialCustomer,
    this.repository,
    this.onReceivePayment,
    this.onViewLedger,
  });

  final String customerId;
  final Customer? initialCustomer;
  final CustomerRepository? repository;
  final void Function(Customer customer)? onReceivePayment;
  final void Function(Customer customer)? onViewLedger;

  @override
  State<CustomerDetailScreen> createState() => _CustomerDetailScreenState();
}

class _CustomerDetailScreenState extends State<CustomerDetailScreen> {
  late final CustomerRepository _repository;
  Customer? _customer;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createCustomerRepository();
    _customer = widget.initialCustomer;
    _loadCustomer();
  }

  Future<void> _loadCustomer() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });

    try {
      final fresh = await _repository.getCustomerById(widget.customerId);
      if (!mounted) return;
      setState(() {
        _customer = fresh;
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
            : 'Could not load customer details.';
        _loading = false;
      });
    }
  }

  Future<void> _editCustomer(Customer customer) async {
    final updated = await Navigator.of(context).push<Customer>(
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(
          customer: customer,
          repository: _repository,
        ),
      ),
    );
    if (updated != null) {
      await _loadCustomer();
    }
  }

  Future<void> _confirmDeactivate(Customer customer) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Deactivate Customer?'),
        content: Text(
          'Hide ${customer.name} from active lists? Their payment and credit history will be kept safely.',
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
      await _repository.updateCustomer(customer.copyWith(isActive: false));
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${customer.name} deactivated')),
      );
      Navigator.of(context).pop();
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not deactivate customer: $error')),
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
    final customer = _customer;

    return Scaffold(
      appBar: AppBar(
        title: Text(customer?.name ?? 'Customer Details'),
        actions: [
          if (customer != null) ...[
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit Customer',
              onPressed: () => _editCustomer(customer),
            ),
            PopupMenuButton<String>(
              onSelected: (value) {
                if (value == 'deactivate') {
                  _confirmDeactivate(customer);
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
      body: _buildBody(customer),
    );
  }

  Widget _buildBody(Customer? customer) {
    if (_loading && customer == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null && customer == null) {
      return ErrorStateView(
        message: _errorMessage!,
        isNetworkError: _isNetworkError,
        onRetry: _loadCustomer,
      );
    }
    if (customer == null) {
      return const ErrorStateView(message: 'Customer not found.');
    }

    return RefreshIndicator(
      onRefresh: _loadCustomer,
      child: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildHeaderCard(customer),
          const SizedBox(height: 16),
          Text(
            'Account Summary',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          _buildMetricsCard(customer),
          const SizedBox(height: 16),
          Text(
            'Credit Limit',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
          ),
          const SizedBox(height: 8),
          _buildCreditUtilisationCard(customer),
          const SizedBox(height: 20),
          SizedBox(
            height: 48,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: Colors.green.shade700,
                foregroundColor: Colors.white,
              ),
              onPressed: () async {
                if (widget.onReceivePayment != null) {
                  widget.onReceivePayment!(customer);
                } else {
                  final result = await Navigator.of(context)
                      .push<CustomerPaymentResult>(
                    MaterialPageRoute(
                      builder: (_) => CustomerPaymentScreen(
                        initialCustomer: customer,
                        customerRepository: _repository,
                      ),
                    ),
                  );
                  if (result != null) {
                    await _loadCustomer();
                  }
                }
              },
              icon: const Icon(Icons.payments_outlined),
              label: const Text('Receive Payment'),
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 48,
            child: OutlinedButton.icon(
              onPressed: () async {
                if (widget.onViewLedger != null) {
                  widget.onViewLedger!(customer);
                } else {
                  await Navigator.of(context).push<void>(
                    MaterialPageRoute(
                      builder: (_) => CustomerLedgerScreen(
                        customerId: customer.id,
                        initialCustomer: customer,
                        customerRepository: _repository,
                      ),
                    ),
                  );
                  await _loadCustomer();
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

  Widget _buildHeaderCard(Customer customer) {
    final isDue = customer.currentOutstandingPaise > 0;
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
                PartyAvatar(name: customer.name, radius: 24),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        customer.name,
                        style: Theme.of(context)
                            .textTheme
                            .titleLarge
                            ?.copyWith(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 2),
                      Text('${customer.mobile} • ${customer.customerType.label}'),
                    ],
                  ),
                ),
                OutstandingBadge(
                  amountPaise: customer.currentOutstandingPaise,
                  isOverdue: customer.overdueAmountPaise > 0,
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
                  Money.formatPaise(customer.currentOutstandingPaise),
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        fontWeight: FontWeight.bold,
                        color: amountColor,
                      ),
                ),
              ],
            ),
            if (customer.address != null ||
                customer.gstin != null ||
                customer.remarks != null) ...[
              const Divider(height: 20),
              if (customer.address != null)
                Text('Address: ${customer.address}'),
              if (customer.gstin != null)
                Text('GSTIN: ${customer.gstin}'),
              if (customer.remarks != null)
                Text('Remarks: ${customer.remarks}'),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildMetricsCard(Customer customer) {
    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            _metricRow(
              'Total Credit Given',
              Money.formatPaise(customer.totalCreditGivenPaise),
              valueColor: Colors.red.shade700,
            ),
            const Divider(),
            _metricRow(
              'Total Payments Received',
              Money.formatPaise(customer.totalPaymentsReceivedPaise),
              valueColor: Colors.green.shade700,
            ),
            const Divider(),
            _metricRow(
              'Last Transaction Date',
              _formatDate(customer.lastTransactionDate),
              valueColor: Colors.grey.shade800,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCreditUtilisationCard(Customer customer) {
    final limit = customer.creditLimitPaise;
    if (limit <= 0) {
      return Card(
        elevation: 1,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: const ListTile(
          leading: Icon(Icons.credit_card_off_outlined),
          title: Text('No credit limit set'),
          subtitle: Text('Edit customer to set a credit limit.'),
        ),
      );
    }

    final outstanding = customer.currentOutstandingPaise;
    final ratio = outstanding <= 0 ? 0.0 : (outstanding / limit).clamp(0.0, 1.0);
    final percent = ((outstanding * 100) ~/ limit).clamp(0, 999);
    final Color barColor = outstanding >= limit
        ? Colors.red.shade700
        : (percent >= 80 ? Colors.orange.shade700 : Colors.green.shade700);

    return Card(
      elevation: 1,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Credit-Limit Utilisation'),
                Text(
                  '$percent%',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: barColor,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            LinearProgressIndicator(
              value: ratio,
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: barColor,
              backgroundColor: Colors.grey.shade200,
            ),
            const SizedBox(height: 8),
            Text(
              '${Money.formatPaise(outstanding)} used of ${Money.formatPaise(limit)} limit',
              style: Theme.of(context).textTheme.bodySmall,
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
