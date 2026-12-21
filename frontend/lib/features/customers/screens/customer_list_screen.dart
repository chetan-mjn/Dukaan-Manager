import 'package:flutter/material.dart';

import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../shared/widgets/party_avatar.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';
import 'customer_detail_screen.dart';
import 'customer_form_screen.dart';

enum _CustomerFilter {
  all('All'),
  due('Due'),
  overdue('Overdue'),
  settled('Settled');

  const _CustomerFilter(this.label);
  final String label;
}

/// Displays the shop's customers with search, status filtering, and quick
/// navigation to add or inspect customer details.
class CustomerListScreen extends StatefulWidget {
  const CustomerListScreen({
    super.key,
    this.repository,
    this.onReceivePayment,
    this.onViewLedger,
  });

  final CustomerRepository? repository;
  final void Function(Customer customer)? onReceivePayment;
  final void Function(Customer customer)? onViewLedger;

  @override
  State<CustomerListScreen> createState() => _CustomerListScreenState();
}

class _CustomerListScreenState extends State<CustomerListScreen> {
  late final CustomerRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  List<Customer> _customers = const [];
  _CustomerFilter _filter = _CustomerFilter.all;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createCustomerRepository();
    _loadCustomers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadCustomers() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });

    try {
      final list = await _repository.listCustomers(
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _customers = list;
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
            : 'Could not load customers. Please try again.';
        _loading = false;
      });
    }
  }

  List<Customer> get _filteredCustomers {
    switch (_filter) {
      case _CustomerFilter.all:
        return _customers;
      case _CustomerFilter.due:
        return _customers.where((c) => c.currentOutstandingPaise > 0).toList();
      case _CustomerFilter.overdue:
        return _customers.where((c) => c.overdueAmountPaise > 0).toList();
      case _CustomerFilter.settled:
        return _customers.where((c) => c.currentOutstandingPaise <= 0).toList();
    }
  }

  Future<void> _openAddCustomer() async {
    final created = await Navigator.of(context).push<Customer>(
      MaterialPageRoute(
        builder: (_) => CustomerFormScreen(repository: _repository),
      ),
    );
    if (created != null) {
      await _loadCustomers();
    }
  }

  Future<void> _openDetails(Customer customer) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => CustomerDetailScreen(
          customerId: customer.id,
          initialCustomer: customer,
          repository: _repository,
          onReceivePayment: widget.onReceivePayment,
          onViewLedger: widget.onViewLedger,
        ),
      ),
    );
    await _loadCustomers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customers'),
        actions: [
          PopupMenuButton<_CustomerFilter>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter customers',
            initialValue: _filter,
            onSelected: (selected) => setState(() => _filter = selected),
            itemBuilder: (context) => _CustomerFilter.values
                .map(
                  (f) => PopupMenuItem(
                    value: f,
                    child: Row(
                      children: [
                        if (f == _filter)
                          const Icon(Icons.check, size: 18)
                        else
                          const SizedBox(width: 18),
                        const SizedBox(width: 8),
                        Text(f.label),
                      ],
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _openAddCustomer,
        icon: const Icon(Icons.add),
        label: const Text('Add Customer'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name or mobile',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadCustomers();
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => _loadCustomers(),
            ),
          ),
          if (_filter != _CustomerFilter.all)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  InputChip(
                    label: Text('Filter: ${_filter.label}'),
                    onDeleted: () =>
                        setState(() => _filter = _CustomerFilter.all),
                  ),
                ],
              ),
            ),
          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        isNetworkError: _isNetworkError,
        onRetry: _loadCustomers,
      );
    }

    final visible = _filteredCustomers;
    if (visible.isEmpty) {
      final hasQueryOrFilter = _searchController.text.trim().isNotEmpty ||
          _filter != _CustomerFilter.all;
      return EmptyStateView(
        title: hasQueryOrFilter ? 'No matching customers' : 'No customers yet',
        subtitle: hasQueryOrFilter
            ? 'Try clearing the search or filter.'
            : 'Add your first customer to track credit and payments.',
        icon: Icons.people_outline,
        actionLabel: hasQueryOrFilter ? null : 'Add Customer',
        onAction: hasQueryOrFilter ? null : _openAddCustomer,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadCustomers,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final customer = visible[index];
          return Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              minVerticalPadding: 12,
              leading: PartyAvatar(name: customer.name),
              title: Text(
                customer.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Row(
                children: [
                  Icon(
                    Icons.person_outline,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      '${customer.mobile} • ${customer.customerType.label}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              trailing: OutstandingBadge(
                amountPaise: customer.currentOutstandingPaise,
                isOverdue: customer.overdueAmountPaise > 0,
              ),
              onTap: () => _openDetails(customer),
            ),
          );
        },
      ),
    );
  }
}
