import 'package:material_ui/material_ui.dart';

const Color reportsGreen = Color(0xFF214D3D);
const Color reportsCream = Color(0xFFF7F7EF);
const Color reportsSage = Color(0xFFDCE9D9);

class ReportsScreen extends StatefulWidget {
  final String token;

  const ReportsScreen({super.key, required this.token});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  String selectedPeriod = 'This Month';

  final List<String> periods = [
    'Today',
    'This Week',
    'This Month',
    'This Year',
  ];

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
      body: SingleChildScrollView(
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
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_month, color: reportsGreen),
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
                        onChanged: (value) {
                          if (value != null) {
                            setState(() {
                              selectedPeriod = value;
                            });
                          }
                        },
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 25),

                sectionHeading('BUSINESS SUMMARY'),

                SizedBox(
                  height: 165,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      summaryCard(
                        title: 'Total Sales',
                        value: '—',
                        icon: Icons.point_of_sale,
                        subtitle: 'Sales amount unavailable',
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        title: 'Total Purchases',
                        value: '—',
                        icon: Icons.shopping_cart,
                        subtitle: 'Purchase amount unavailable',
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        title: 'Transactions',
                        value: '—',
                        icon: Icons.receipt_long,
                        subtitle: 'Transaction count unavailable',
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        title: 'Profit',
                        value: '—',
                        icon: Icons.trending_up,
                        subtitle: 'Profit data unavailable',
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                sectionHeading('SALES REPORT'),

                reportSection(
                  icon: Icons.trending_up,
                  title: 'Sales Summary',
                  description:
                      'Review sales totals and completed transactions.',
                  status: 'Awaiting sales records',
                ),

                const SizedBox(height: 14),

                reportSection(
                  icon: Icons.receipt_long,
                  title: 'Invoice Overview',
                  description: 'Review invoices and customer payment activity.',
                  status: 'Awaiting invoice records',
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
                  description: 'Review available products and stock levels.',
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
                          'Reports will display actual business figures '
                          'once sales, purchases, payments and inventory '
                          'records are connected to the backend.',
                          style: TextStyle(color: reportsGreen, fontSize: 12),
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
      ),
    );
  }
}
