import 'package:flutter/material.dart';

import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../shared/widgets/party_avatar.dart';
import '../models/supplier.dart';
import '../repositories/supplier_repository.dart';
import 'supplier_detail_screen.dart';
import 'supplier_form_screen.dart';

enum _SupplierFilter {
  all('All'),
  due('Due'),
  settled('Settled');

  const _SupplierFilter(this.label);
  final String label;
}

/// Displays the shop's suppliers with search, status filtering, and quick
/// navigation to add or inspect supplier details.
class SupplierListScreen extends StatefulWidget {
  const SupplierListScreen({
    super.key,
    this.repository,
    this.onMakePayment,
    this.onViewLedger,
  });

  final SupplierRepository? repository;
  final void Function(Supplier supplier)? onMakePayment;
  final void Function(Supplier supplier)? onViewLedger;

  @override
  State<SupplierListScreen> createState() => _SupplierListScreenState();
}

class _SupplierListScreenState extends State<SupplierListScreen> {
  late final SupplierRepository _repository;
  final TextEditingController _searchController = TextEditingController();

  List<Supplier> _suppliers = const [];
  _SupplierFilter _filter = _SupplierFilter.all;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ?? createSupplierRepository();
    _loadSuppliers();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadSuppliers() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });

    try {
      final list = await _repository.listSuppliers(
        query: _searchController.text,
      );
      if (!mounted) return;
      setState(() {
        _suppliers = list;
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
            : 'Could not load suppliers. Please try again.';
        _loading = false;
      });
    }
  }

  List<Supplier> get _filteredSuppliers {
    switch (_filter) {
      case _SupplierFilter.all:
        return _suppliers;
      case _SupplierFilter.due:
        return _suppliers.where((s) => s.currentOutstandingPaise > 0).toList();
      case _SupplierFilter.settled:
        return _suppliers.where((s) => s.currentOutstandingPaise <= 0).toList();
    }
  }

  Future<void> _openAddSupplier() async {
    final created = await Navigator.of(context).push<Supplier>(
      MaterialPageRoute(
        builder: (_) => SupplierFormScreen(repository: _repository),
      ),
    );
    if (created != null) {
      await _loadSuppliers();
    }
  }

  Future<void> _openDetails(Supplier supplier) async {
    await Navigator.of(context).push<void>(
      MaterialPageRoute(
        builder: (_) => SupplierDetailScreen(
          supplierId: supplier.id,
          initialSupplier: supplier,
          repository: _repository,
          onMakePayment: widget.onMakePayment,
          onViewLedger: widget.onViewLedger,
        ),
      ),
    );
    await _loadSuppliers();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suppliers'),
        actions: [
          PopupMenuButton<_SupplierFilter>(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter suppliers',
            initialValue: _filter,
            onSelected: (selected) => setState(() => _filter = selected),
            itemBuilder: (context) => _SupplierFilter.values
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
        onPressed: _openAddSupplier,
        icon: const Icon(Icons.add),
        label: const Text('Add Supplier'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Search by name, contact or mobile',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: _searchController.text.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.clear),
                        onPressed: () {
                          _searchController.clear();
                          _loadSuppliers();
                        },
                      ),
                border: const OutlineInputBorder(),
              ),
              onChanged: (_) => _loadSuppliers(),
            ),
          ),
          if (_filter != _SupplierFilter.all)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Row(
                children: [
                  InputChip(
                    label: Text('Filter: ${_filter.label}'),
                    onDeleted: () =>
                        setState(() => _filter = _SupplierFilter.all),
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
        onRetry: _loadSuppliers,
      );
    }

    final visible = _filteredSuppliers;
    if (visible.isEmpty) {
      final hasQueryOrFilter = _searchController.text.trim().isNotEmpty ||
          _filter != _SupplierFilter.all;
      return EmptyStateView(
        title: hasQueryOrFilter ? 'No matching suppliers' : 'No suppliers yet',
        subtitle: hasQueryOrFilter
            ? 'Try clearing the search or filter.'
            : 'Add your first supplier to track purchases and payments.',
        icon: Icons.storefront_outlined,
        actionLabel: hasQueryOrFilter ? null : 'Add Supplier',
        onAction: hasQueryOrFilter ? null : _openAddSupplier,
      );
    }

    return RefreshIndicator(
      onRefresh: _loadSuppliers,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 88),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final supplier = visible[index];
          return Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              minVerticalPadding: 12,
              leading: PartyAvatar(name: supplier.name),
              title: Text(
                supplier.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Row(
                children: [
                  Icon(
                    Icons.storefront_outlined,
                    size: 14,
                    color: Colors.grey.shade600,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      supplier.contactPerson == null
                          ? supplier.mobile
                          : '${supplier.contactPerson} • ${supplier.mobile}',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              trailing: OutstandingBadge(
                amountPaise: supplier.currentOutstandingPaise,
              ),
              onTap: () => _openDetails(supplier),
            ),
          );
        },
      ),
    );
  }
}
