import 'package:flutter/material.dart';

import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../models/customer.dart';
import '../repositories/customer_repository.dart';

/// Reusable customer picker widget for Intern 4 payments and Intern 5 sales.
class CustomerPicker extends StatelessWidget {
  const CustomerPicker({
    super.key,
    this.selectedCustomer,
    required this.onChanged,
    this.repository,
    this.allowWalkIn = true,
    this.labelText = 'Customer',
  });

  final Customer? selectedCustomer;
  final ValueChanged<Customer?> onChanged;
  final CustomerRepository? repository;
  final bool allowWalkIn;
  final String labelText;

  Future<void> _openPicker(BuildContext context) async {
    final repo = repository ?? createCustomerRepository();
    final result = await showModalBottomSheet<_PickerResult<Customer>>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _CustomerPickerSheet(
        repository: repo,
        allowWalkIn: allowWalkIn,
      ),
    );
    if (result != null && result.confirmed) {
      onChanged(result.value);
    }
  }

  @override
  Widget build(BuildContext context) {
    final customer = selectedCustomer;
    return InkWell(
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: labelText,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: customer == null
            ? Text(
                allowWalkIn
                    ? 'Walk-in Customer (Tap to select)'
                    : 'Tap to select customer',
                style: TextStyle(color: Colors.grey.shade700),
              )
            : Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          customer.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          customer.mobile,
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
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
      ),
    );
  }
}

class _PickerResult<T> {
  const _PickerResult({required this.confirmed, this.value});
  final bool confirmed;
  final T? value;
}

class _CustomerPickerSheet extends StatefulWidget {
  const _CustomerPickerSheet({
    required this.repository,
    required this.allowWalkIn,
  });

  final CustomerRepository repository;
  final bool allowWalkIn;

  @override
  State<_CustomerPickerSheet> createState() => _CustomerPickerSheetState();
}

class _CustomerPickerSheetState extends State<_CustomerPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Customer> _customers = const [];
  bool _loading = true;
  String? _error;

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
      _loading = true;
      _error = null;
    });
    try {
      final list = await widget.repository.listCustomers(
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _customers = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load customers: $e';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SizedBox(
        height: MediaQuery.of(context).size.height * 0.72,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: 'Search customer by name or mobile',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _load(),
              ),
            ),
            if (widget.allowWalkIn)
              ListTile(
                leading: const Icon(Icons.person_outline),
                title: const Text('Walk-in Customer'),
                subtitle: const Text('No customer account selected'),
                onTap: () => Navigator.of(context).pop(
                  const _PickerResult<Customer>(confirmed: true, value: null),
                ),
              ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? ErrorStateView(message: _error!, onRetry: _load)
                      : _customers.isEmpty
                          ? const EmptyStateView(
                              title: 'No matching customers',
                              subtitle: 'Try a different name or mobile number.',
                            )
                          : ListView.separated(
                              itemCount: _customers.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final c = _customers[index];
                                return ListTile(
                                  title: Text(c.name),
                                  subtitle: Text(
                                    '${c.mobile} • ${c.customerType.label}',
                                  ),
                                  trailing: OutstandingBadge(
                                    amountPaise: c.currentOutstandingPaise,
                                    isOverdue: c.overdueAmountPaise > 0,
                                    compact: true,
                                  ),
                                  onTap: () => Navigator.of(context).pop(
                                    _PickerResult<Customer>(
                                      confirmed: true,
                                      value: c,
                                    ),
                                  ),
                                );
                              },
                            ),
            ),
          ],
        ),
      ),
    );
  }
}
