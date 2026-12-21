import 'package:flutter/material.dart';

import '../../customers/models/customer.dart';
import '../../customers/screens/customer_detail_screen.dart';
import '../../shared/utils/money.dart';
import '../../shared/widgets/empty_state_view.dart';
import '../../shared/widgets/error_state_view.dart';
import '../../shared/widgets/outstanding_badge.dart';
import '../../shared/widgets/party_avatar.dart';
import '../repositories/ledger_repository.dart';

/// Shows overdue customer balances and credit-limit utilisation across
/// customers with outstanding credit.
class CustomerCreditOverviewScreen extends StatefulWidget {
  const CustomerCreditOverviewScreen({
    super.key,
    this.ledgerRepository,
    this.initialOverdueOnly = false,
  });

  final LedgerRepository? ledgerRepository;
  final bool initialOverdueOnly;

  @override
  State<CustomerCreditOverviewScreen> createState() =>
      _CustomerCreditOverviewScreenState();
}

class _CustomerCreditOverviewScreenState
    extends State<CustomerCreditOverviewScreen> {
  late final LedgerRepository _repository;
  late bool _overdueOnly;
  List<Customer> _customers = const [];
  bool _loading = true;
  String? _errorMessage;
  bool _isNetworkError = false;

  @override
  void initState() {
    super.initState();
    _repository = widget.ledgerRepository ?? createLedgerRepository();
    _overdueOnly = widget.initialOverdueOnly;
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _errorMessage = null;
      _isNetworkError = false;
    });

    try {
      final list = await _repository.getCustomerOutstandingReport(
        onlyPositive: true,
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
            : 'Could not load customer credit overview.';
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final visible = _overdueOnly
        ? _customers.where((c) => c.overdueAmountPaise > 0).toList()
        : _customers;

    return Scaffold(
      appBar: AppBar(title: const Text('Customer Credit & Overdue')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
            child: Row(
              children: [
                ChoiceChip(
                  label: const Text('All Outstanding'),
                  selected: !_overdueOnly,
                  onSelected: (_) => setState(() => _overdueOnly = false),
                ),
                const SizedBox(width: 8),
                ChoiceChip(
                  label: const Text('Overdue Only'),
                  selected: _overdueOnly,
                  onSelected: (_) => setState(() => _overdueOnly = true),
                ),
              ],
            ),
          ),
          Expanded(child: _buildList(visible)),
        ],
      ),
    );
  }

  Widget _buildList(List<Customer> visible) {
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
      return EmptyStateView(
        title: _overdueOnly
            ? 'No overdue balances'
            : 'No outstanding customer balances',
        subtitle: _overdueOnly
            ? 'All customers are within their due period.'
            : 'All customer accounts are settled.',
        icon: Icons.check_circle_outline,
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        padding: const EdgeInsets.all(16),
        itemCount: visible.length,
        separatorBuilder: (_, __) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final c = visible[index];
          final hasLimit = c.creditLimitPaise > 0;
          final ratio = hasLimit
              ? (c.currentOutstandingPaise / c.creditLimitPaise).clamp(0.0, 1.0)
              : 0.0;
          final percent = hasLimit
              ? ((c.currentOutstandingPaise * 100) ~/ c.creditLimitPaise)
                  .clamp(0, 999)
              : 0;

          return Card(
            elevation: 1,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              onTap: () async {
                await Navigator.of(context).push<void>(
                  MaterialPageRoute(
                    builder: (_) => CustomerDetailScreen(
                      customerId: c.id,
                      initialCustomer: c,
                    ),
                  ),
                );
                await _load();
              },
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        PartyAvatar(name: c.name),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                c.name,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 16,
                                ),
                              ),
                              Text(c.mobile),
                            ],
                          ),
                        ),
                        OutstandingBadge(
                          amountPaise: c.currentOutstandingPaise,
                          isOverdue: c.overdueAmountPaise > 0,
                        ),
                      ],
                    ),
                    if (hasLimit) ...[
                      const SizedBox(height: 12),
                      LinearProgressIndicator(
                        value: ratio,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(4),
                        color: percent >= 100
                            ? Colors.red.shade700
                            : (percent >= 80
                                ? Colors.orange.shade700
                                : Colors.green.shade700),
                        backgroundColor: Colors.grey.shade200,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Limit utilisation: $percent% (${Money.formatPaise(c.currentOutstandingPaise)} / ${Money.formatPaise(c.creditLimitPaise)})',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
