import 'package:flutter/material.dart';

import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../models/supplier.dart';
import '../repositories/supplier_repository.dart';

/// Reusable supplier picker widget for Intern 4 payments and Intern 5 purchases.
class SupplierPicker extends StatelessWidget {
  const SupplierPicker({
    super.key,
    this.selectedSupplier,
    required this.onChanged,
    this.repository,
    this.labelText = 'Supplier',
  });

  final Supplier? selectedSupplier;
  final ValueChanged<Supplier> onChanged;
  final SupplierRepository? repository;
  final String labelText;

  Future<void> _openPicker(BuildContext context) async {
    final repo = repository ?? createSupplierRepository();
    final selected = await showModalBottomSheet<Supplier>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _SupplierPickerSheet(repository: repo),
    );
    if (selected != null) {
      onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final supplier = selectedSupplier;
    return InkWell(
      onTap: () => _openPicker(context),
      borderRadius: BorderRadius.circular(8),
      child: InputDecorator(
        decoration: InputDecoration(
          labelText: labelText,
          border: const OutlineInputBorder(),
          suffixIcon: const Icon(Icons.arrow_drop_down),
        ),
        child: supplier == null
            ? Text(
                'Tap to select supplier',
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
                          supplier.name,
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Text(
                          supplier.mobile,
                          style: Theme.of(context).textTheme.bodySmall,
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
      ),
    );
  }
}

class _SupplierPickerSheet extends StatefulWidget {
  const _SupplierPickerSheet({required this.repository});

  final SupplierRepository repository;

  @override
  State<_SupplierPickerSheet> createState() => _SupplierPickerSheetState();
}

class _SupplierPickerSheetState extends State<_SupplierPickerSheet> {
  final TextEditingController _searchController = TextEditingController();
  List<Supplier> _suppliers = const [];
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
      final list = await widget.repository.listSuppliers(
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _suppliers = list;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Could not load suppliers: $e';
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
                  hintText: 'Search supplier by name, contact or mobile',
                  prefixIcon: Icon(Icons.search),
                  border: OutlineInputBorder(),
                ),
                onChanged: (_) => _load(),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? ErrorStateView(message: _error!, onRetry: _load)
                      : _suppliers.isEmpty
                          ? const EmptyStateView(
                              title: 'No matching suppliers',
                              subtitle: 'Try a different name or mobile number.',
                            )
                          : ListView.separated(
                              itemCount: _suppliers.length,
                              separatorBuilder: (_, __) =>
                                  const Divider(height: 1),
                              itemBuilder: (context, index) {
                                final s = _suppliers[index];
                                return ListTile(
                                  title: Text(s.name),
                                  subtitle: Text(
                                    s.contactPerson == null
                                        ? s.mobile
                                        : '${s.contactPerson} • ${s.mobile}',
                                  ),
                                  trailing: OutstandingBadge(
                                    amountPaise: s.currentOutstandingPaise,
                                    compact: true,
                                  ),
                                  onTap: () => Navigator.of(context).pop(s),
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
