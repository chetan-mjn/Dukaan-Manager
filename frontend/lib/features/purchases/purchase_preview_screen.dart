
import 'package:material_ui/material_ui.dart';
import '../../models/purchase.dart';

const Color previewGreen = Color(0xFF214D3D);
const Color previewCream = Color(0xFFF7F7EF);
const Color previewSage = Color(0xFFDCE9D9);

class PurchasePreviewScreen extends StatelessWidget {
  final Purchase purchase;
  final String supplierName;

  const PurchasePreviewScreen({
    super.key,
    required this.purchase,
    required this.supplierName,
  });

  String formatPrice(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  String get formattedDate {
    return '${purchase.purchaseDate.day.toString().padLeft(2, '0')}/'
        '${purchase.purchaseDate.month.toString().padLeft(2, '0')}/'
        '${purchase.purchaseDate.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: previewCream,
      appBar: AppBar(
        backgroundColor: previewGreen,
        foregroundColor: Colors.white,
        title: const Text('Purchase Preview'),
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
                  'Purchase Summary',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: previewGreen,
                  ),
                ),
                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Supplier: $supplierName'),
                      const SizedBox(height: 10),
                      Text('Purchase ID: ${purchase.purchaseId}'),
                      const SizedBox(height: 10),
                      Text('Date: $formattedDate'),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PURCHASED PRODUCTS',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: previewGreen,
                        ),
                      ),
                      const Divider(),
                      for (final item in purchase.items) ...[
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment:
                                    CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.productName,
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  Text(
                                    '${item.quantity} × ${formatPrice(item.purchasePrice)}',
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              formatPrice(item.totalPrice),
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                        const Divider(),
                      ],
                      const SizedBox(height: 10),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'TOTAL PURCHASE',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: previewGreen,
                            ),
                          ),
                          Text(
                            formatPrice(purchase.totalAmount),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: previewGreen,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: () => Navigator.pop(context),
                    child: const Text('Back to Purchases'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
