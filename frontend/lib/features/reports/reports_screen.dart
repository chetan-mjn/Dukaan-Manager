import 'package:material_ui/material_ui.dart';

import '../../models/sale.dart';
import '../../services/sales_repository.dart';
import '../sales/invoice_preview_screen.dart';

const Color reportsGreen = Color(0xFF214D3D);
const Color reportsCream = Color(0xFFF7F7EF);
const Color reportsSage = Color(0xFFDCE9D9);

class ReportsScreen extends StatefulWidget {
  final String token;
  final SalesRepository salesRepository;
  final DateTime? initialDate;

  const ReportsScreen({
    super.key,
    required this.token,
    required this.salesRepository,
    this.initialDate,
  });

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String selectedPeriod = 'This Month';
  DateTimeRange? _customDateRange;

  final List<String> periods = [
    'Today',
    'This Week',
    'This Month',
    'This Year',
    'Custom Range',
  ];

  DateTime get _referenceDate => widget.initialDate ?? DateTime.now();

  DateTimeRange get _activeDateRange {
    final now = _referenceDate;
    final today = DateTime(now.year, now.month, now.day);

    switch (selectedPeriod) {
      case 'Today':
        return DateTimeRange(start: today, end: today);
      case 'This Week':
        final startOfWeek = DateTime(
          today.year,
          today.month,
          today.day - (today.weekday - 1),
        );
        final endOfWeek = DateTime(
          startOfWeek.year,
          startOfWeek.month,
          startOfWeek.day + 6,
        );
        return DateTimeRange(start: startOfWeek, end: endOfWeek);
      case 'This Year':
        return DateTimeRange(
          start: DateTime(today.year, 1, 1),
          end: DateTime(today.year, 12, 31),
        );
      case 'Custom Range':
        return _customDateRange ?? DateTimeRange(start: today, end: today);
      case 'This Month':
      default:
        return DateTimeRange(
          start: DateTime(today.year, today.month, 1),
          end: DateTime(today.year, today.month + 1, 0),
        );
    }
  }

  String _formatDate(DateTime date) {
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  String _formatDateTime(DateTime date) {
    final hour = date.hour.toString().padLeft(2, '0');
    final minute = date.minute.toString().padLeft(2, '0');
    return '${_formatDate(date)} · $hour:$minute';
  }

  String _formatPrice(double amount) {
    return '\u20B9${amount.toStringAsFixed(2)}';
  }

  String _formatRangeLabel(DateTimeRange range) {
    final startText = _formatDate(range.start);
    final endText = _formatDate(range.end);
    if (startText == endText) {
      return startText;
    }
    return '$startText – $endText';
  }

  Future<void> _pickCustomDateRange() async {
    final currentRange = _activeDateRange;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
      initialDateRange: currentRange,
    );

    if (picked != null && mounted) {
      setState(() {
        _customDateRange = picked;
        selectedPeriod = 'Custom Range';
      });
    }
  }

  Widget _transactionCard(Sale sale) {
    final itemCount = sale.items.fold<int>(
      0,
      (sum, item) => sum + item.quantity.toInt(),
    );

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () {
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => InvoicePreviewScreen(sale: sale),
            ),
          );
        },
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: reportsSage),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: reportsSage,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Icon(
                  Icons.receipt_long,
                  color: reportsGreen,
                  size: 22,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      sale.saleId,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        color: reportsGreen,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _formatDateTime(sale.saleDate),
                      style: const TextStyle(
                        color: Colors.black54,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '$itemCount ${itemCount == 1 ? 'item' : 'items'}'
                      '${sale.discount > 0 ? ' · Discount: ${_formatPrice(sale.discount)}' : ''}',
                      style: const TextStyle(
                        color: Colors.black45,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    _formatPrice(sale.totalAmount),
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      color: reportsGreen,
                      fontSize: 15,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Icon(
                    Icons.chevron_right,
                    color: reportsGreen,
                    size: 18,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
    required String subtitle,
  }) {
    return Container(
      width: 220,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: reportsSage),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Icon(icon, color: reportsGreen, size: 27),
              const Icon(Icons.more_horiz, color: Colors.black38),
            ],
          ),
          const SizedBox(height: 15),
          Text(
            title,
            style: const TextStyle(color: Colors.black54, fontSize: 13),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: reportsGreen,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            subtitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(color: Colors.black45, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget reportSection({
    required IconData icon,
    required String title,
    required String description,
    required String status,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: reportsSage),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: reportsSage,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: reportsGreen, size: 25),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: reportsGreen,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(color: Colors.black54, fontSize: 12),
                ),
                const SizedBox(height: 7),
                Text(
                  status,
                  style: const TextStyle(
                    color: Colors.black45,
                    fontSize: 11,
                    fontStyle: FontStyle.italic,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.chevron_right, color: reportsGreen),
        ],
      ),
    );
  }

  Widget sectionHeading(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        title,
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
          color: reportsGreen,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: reportsCream,
      appBar: AppBar(
        backgroundColor: reportsGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Reports',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
      ),
      body: ListenableBuilder(
        listenable: widget.salesRepository,
        builder: (context, _) {
          final activeRange = _activeDateRange;
          final filteredSales = widget.salesRepository.getSalesForDateRange(
            activeRange.start,
            activeRange.end,
          );
          final totalSales = widget.salesRepository.getTotalSales(
            filteredSales,
          );
          final totalDiscounts = widget.salesRepository.getTotalDiscounts(
            filteredSales,
          );
          final transactionCount = widget.salesRepository.getTransactionCount(
            filteredSales,
          );
          final totalItemsSold = widget.salesRepository.getTotalItemsSold(
            filteredSales,
          );

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 850),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Business Overview',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.bold,
                        color: reportsGreen,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Track your shop performance and business activity.',
                      style: TextStyle(color: Colors.black54, fontSize: 13),
                    ),

                    const SizedBox(height: 22),

                    // Report period selector
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: reportsSage),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              const Icon(
                                Icons.calendar_month,
                                color: reportsGreen,
                              ),
                              const SizedBox(width: 10),
                              const Expanded(
                                child: Text(
                                  'Report Period',
                                  style: TextStyle(
                                    color: reportsGreen,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                              DropdownButton<String>(
                                value: selectedPeriod,
                                underline: const SizedBox(),
                                dropdownColor: Colors.white,
                                items: periods.map((period) {
                                  return DropdownMenuItem(
                                    value: period,
                                    child: Text(period),
                                  );
                                }).toList(),
                                onChanged: (value) async {
                                  if (value == null) return;
                                  if (value == 'Custom Range') {
                                    await _pickCustomDateRange();
                                    return;
                                  }
                                  setState(() {
                                    selectedPeriod = value;
                                  });
                                },
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Showing: ${_formatRangeLabel(activeRange)}',
                                style: const TextStyle(
                                  color: Colors.black54,
                                  fontSize: 12,
                                ),
                              ),
                              if (selectedPeriod == 'Custom Range')
                                TextButton.icon(
                                  onPressed: _pickCustomDateRange,
                                  icon: const Icon(
                                    Icons.date_range,
                                    size: 16,
                                    color: reportsGreen,
                                  ),
                                  label: const Text(
                                    'Change Range',
                                    style: TextStyle(
                                      color: reportsGreen,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 25),

                    sectionHeading('BUSINESS SUMMARY'),

                    SingleChildScrollView(
                      scrollDirection: Axis.horizontal,
                      child: IntrinsicHeight(
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            summaryCard(
                              title: 'Total Sales',
                              value: _formatPrice(totalSales),
                              icon: Icons.point_of_sale,
                              subtitle: totalDiscounts > 0
                                  ? 'Discounts: ${_formatPrice(totalDiscounts)}'
                                  : 'Session sales for selected period',
                            ),
                            const SizedBox(width: 12),
                            summaryCard(
                              title: 'Total Purchases',
                              value: '—',
                              icon: Icons.shopping_cart,
                              subtitle: 'Purchase API pending',
                            ),
                            const SizedBox(width: 12),
                            summaryCard(
                              title: 'Transactions',
                              value: '$transactionCount',
                              icon: Icons.receipt_long,
                              subtitle:
                                  '$totalItemsSold ${totalItemsSold == 1 ? 'item' : 'items'} sold',
                            ),
                            const SizedBox(width: 12),
                            summaryCard(
                              title: 'Profit',
                              value: '—',
                              icon: Icons.trending_up,
                              subtitle: 'Requires purchase & cost data',
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 28),

                    sectionHeading('SALES REPORT'),

                    reportSection(
                      icon: Icons.trending_up,
                      title: 'Sales Summary',
                      description:
                          'Review sales totals and completed transactions.',
                      status: transactionCount == 0
                          ? 'No sales recorded for this period'
                          : '$transactionCount ${transactionCount == 1 ? 'transaction' : 'transactions'} · ${_formatPrice(totalSales)} · $totalItemsSold ${totalItemsSold == 1 ? 'item' : 'items'} sold',
                    ),

                    const SizedBox(height: 14),

                    if (filteredSales.isEmpty)
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: reportsSage),
                        ),
                        child: const Column(
                          children: [
                            Icon(
                              Icons.receipt_long_outlined,
                              color: reportsGreen,
                              size: 32,
                            ),
                            SizedBox(height: 8),
                            Text(
                              'No sales transactions found',
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: reportsGreen,
                              ),
                            ),
                            SizedBox(height: 4),
                            Text(
                              'Complete a sale or select another date range to view transactions.',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                color: Colors.black54,
                                fontSize: 12,
                              ),
                            ),
                          ],
                        ),
                      )
                    else
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (int i = 0; i < filteredSales.length; i++) ...[
                            _transactionCard(filteredSales[i]),
                            if (i != filteredSales.length - 1)
                              const SizedBox(height: 10),
                          ],
                        ],
                      ),

                    const SizedBox(height: 14),

                    reportSection(
                      icon: Icons.receipt_long,
                      title: 'Invoice Overview',
                      description:
                          'Review invoices and customer payment activity.',
                      status: 'Awaiting backend invoice & payment records',
                    ),

                    const SizedBox(height: 26),

                    sectionHeading('PURCHASE REPORT'),

                    reportSection(
                      icon: Icons.inventory_2_outlined,
                      title: 'Purchase Summary',
                      description:
                          'Review purchase totals and supplier transactions.',
                      status: 'Awaiting purchase records',
                    ),

                    const SizedBox(height: 14),

                    reportSection(
                      icon: Icons.local_shipping_outlined,
                      title: 'Supplier Overview',
                      description: 'View supplier-related purchase activity.',
                      status: 'Awaiting supplier records',
                    ),

                    const SizedBox(height: 26),

                    sectionHeading('INVENTORY REPORT'),

                    reportSection(
                      icon: Icons.warehouse_outlined,
                      title: 'Stock Overview',
                      description:
                          'Review available products and stock levels.',
                      status: 'Awaiting inventory records',
                    ),

                    const SizedBox(height: 14),

                    reportSection(
                      icon: Icons.swap_vert,
                      title: 'Stock Movement',
                      description: 'Monitor stock additions and reductions.',
                      status: 'Awaiting stock movement records',
                    ),

                    const SizedBox(height: 24),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: reportsSage,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.info_outline, color: reportsGreen),
                          SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              'Sales totals and transactions reflect sales recorded '
                              'in the current app session. Persistent reporting, '
                              'purchases, payments and inventory figures will connect '
                              'once the backend APIs are available.',
                              style: TextStyle(
                                color: reportsGreen,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 20),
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
