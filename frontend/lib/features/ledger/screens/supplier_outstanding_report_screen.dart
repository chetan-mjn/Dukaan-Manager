import 'package:flutter/material.dart';

import '../../shared/utils/money.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../shared/widgets/party_avatar.dart';
import '../../suppliers/models/supplier.dart';
import '../../suppliers/screens/supplier_detail_screen.dart';
import '../repositories/ledger_repository.dart';

/// Report of all suppliers with positive outstanding balances, with optional
/// last-transaction date-range filtering.
class SupplierOutstandingReportScreen extends StatefulWidget {
  const SupplierOutstandingReportScreen({
    super.key,
    this.ledgerRepository,
  });

  final LedgerRepository? ledgerRepository;

  @override
  State<SupplierOutstandingReportScreen> createState() =>
      _SupplierOutstandingReportScreenState();
}

class _SupplierOutstandingReportScreenState
    extends State<SupplierOutstandingReportScreen> {
  late final LedgerRepository _repository;
  List<Supplier> _suppliers = const [];
  DateTimeRange? _dateRange;
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.ledgerRepository ?? createLedgerRepository();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });
    try {
      final list = await _repository.getSupplierOutstandingReport(
        onlyPositive: true,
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
            : 'Could not load supplier outstanding report.';
        _loading = false;
      });
    }
  }

  Future<void> _pickDateRange() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: now,
      initialDateRange: _dateRange,
    );
    if (picked != null) {
      setState(() => _dateRange = picked);
    }
  }

  List<Supplier> get _filteredSuppliers {
    final range = _dateRange;
    if (range == null) return _suppliers;
    final start = DateTime(range.start.year, range.start.month, range.start.day);
    final endExclusive =
        DateTime(range.end.year, range.end.month, range.end.day + 1);
    return _suppliers.where((s) {
      final txDate = s.lastTransactionDate;
      if (txDate == null) return false;
      return !txDate.isBefore(start) && txDate.isBefore(endExclusive);
    }).toList();
  }

  String _formatDate(DateTime date) {
    final d = date.day.toString().padLeft(2, '0');
    final m = date.month.toString().padLeft(2, '0');
    return '$d/$m/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    final visible = _filteredSuppliers;
    final totalPaise = visible.fold<int>(
      0,
      (sum, s) => sum + s.currentOutstandingPaise,
    );

    return Scaffold(
      appBar: AppBar(
        title: const Text('Supplier Outstanding Report'),
        actions: [
          IconButton(
            icon: const Icon(Icons.date_range),
            tooltip: 'Filter by date range',
            onPressed: _pickDateRange,
          ),
        ],
      ),
      body: Column(
        children: [
          if (_dateRange != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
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
          if (!_loading && _errorMessage == null)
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
                    Text(
                      'Suppliers payable: ${visible.length}',
                      style: const TextStyle(fontWeight: FontWeight.w500),
                    ),
                    Text(
                      Money.formatPaise(totalPaise),
                      textAlign: TextAlign.right,
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: totalPaise > 0
                                ? Colors.red.shade700
                                : Colors.green.shade700,
                          ),
                    ),
                  ],
                ),
              ),
            ),
          Expanded(child: _buildBody(visible)),
        ],
      ),
    );
  }

  Widget _buildBody(List<Supplier> visible) {
    if (_loading) {
      return const Center(child: CircularProgressIndicator());
    }
    if (_errorMessage != null) {
      return ErrorStateView(
        message: _errorMessage!,
        isNetworkError: _isNetworkError,
        onRetry: _load,
      );
    }
    if (visible.isEmpty) {
      return const EmptyStateView(
        title: 'No supplier dues found',
        subtitle: 'All matching supplier accounts are settled.',
        icon: Icons.check_circle_outline,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final s = visible[index];
          return Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: ListTile(
              minVerticalPadding: 10,
              leading: PartyAvatar(name: s.name),
              title: Text(
                s.name,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                s.lastTransactionDate == null
                    ? s.mobile
                    : '${s.mobile} • Last tx: ${_formatDate(s.lastTransactionDate!)}',
              ),
              trailing: OutstandingBadge(amountPaise: s.currentOutstandingPaise),
              onTap: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => SupplierDetailScreen(
                      supplierId: s.id,
                      initialSupplier: s,
                    ),
                  ),
                );
                await _load();
              },
            ),
          );
        },
      ),
    );
  }
}
