
import 'package:material_ui/material_ui.dart';

const Color reportsGreen = Color(0xFF214D3D);
const Color reportsCream = Color(0xFFF7F7EF);
const Color reportsSage = Color(0xFFDCE9D9);

class ReportsScreen extends StatelessWidget {
  const ReportsScreen({super.key});

  Widget summaryCard({
    required String title,
    required String value,
    required IconData icon,
  }) {
    return Container(
      width: 155,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: reportsSage),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: reportsGreen, size: 28),
          const SizedBox(height: 12),
          Text(
            title,
            style: const TextStyle(
              color: Colors.black54,
              fontSize: 13,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: const TextStyle(
              color: reportsGreen,
              fontSize: 19,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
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
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Business Overview',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: reportsGreen,
                  ),
                ),
                const SizedBox(height: 6),
                const Text(
                  'View your shop performance at a glance.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),

                const Text(
                  'SUMMARY',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: reportsGreen,
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  height: 145,
                  child: ListView(
                    scrollDirection: Axis.horizontal,
                    children: [
                      summaryCard(
                        title: 'Total Sales',
                        value: '₹0.00',
                        icon: Icons.point_of_sale,
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        title: 'Purchases',
                        value: '₹0.00',
                        icon: Icons.shopping_cart,
                      ),
                      const SizedBox(width: 12),
                      summaryCard(
                        title: 'Transactions',
                        value: '0',
                        icon: Icons.receipt_long,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                const Text(
                  'SALES REPORT',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: reportsGreen,
                  ),
                ),
                const SizedBox(height: 12),

                reportSection(
                  icon: Icons.trending_up,
                  title: 'Sales Summary',
                  description:
                      'Review total sales and completed transactions.',
                ),

                const SizedBox(height: 14),

                const Text(
                  'PURCHASE REPORT',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: reportsGreen,
                  ),
                ),
                const SizedBox(height: 12),

                reportSection(
                  icon: Icons.inventory_2_outlined,
                  title: 'Purchase Summary',
                  description:
                      'Review purchases and supplier transactions.',
                ),

                const SizedBox(height: 14),

                const Text(
                  'INVENTORY REPORT',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: reportsGreen,
                  ),
                ),
                const SizedBox(height: 12),

                reportSection(
                  icon: Icons.warehouse_outlined,
                  title: 'Stock Overview',
                  description:
                      'Review available products and stock movement.',
                ),

                const SizedBox(height: 24),

                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: reportsSage,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Text(
                    'Report data will be available once sales, '
                    'purchases and inventory records are connected '
                    'to the backend.',
                    style: TextStyle(
                      color: reportsGreen,
                      fontSize: 13,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget reportSection({
    required IconData icon,
    required String title,
    required String description,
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
          Icon(icon, color: reportsGreen, size: 28),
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
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  description,
                  style: const TextStyle(
                    color: Colors.black54,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
