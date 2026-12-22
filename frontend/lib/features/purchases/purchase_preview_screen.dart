import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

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
    return '\u20B9${amount.toStringAsFixed(2)}';
  }

  String get formattedDate {
    return '${purchase.purchaseDate.day.toString().padLeft(2, '0')}/'
        '${purchase.purchaseDate.month.toString().padLeft(2, '0')}/'
        '${purchase.purchaseDate.year}';
  }

  Future<Uint8List> _generatePurchasePdf(PdfPageFormat format) async {
    final pdf = pw.Document();

    pdf.addPage(
      pw.MultiPage(
        pageFormat: format,
        margin: const pw.EdgeInsets.all(32),
        build: (context) => [
          pw.Center(
            child: pw.Text(
              'DUKAAN MANAGER',
              style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 8),
          pw.Center(
            child: pw.Text(
              'PURCHASE RECORD',
              style: pw.TextStyle(fontSize: 18, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.SizedBox(height: 25),

          pw.Text('Supplier: $supplierName'),
          pw.SizedBox(height: 8),
          pw.Text('Purchase ID: ${purchase.purchaseId}'),
          pw.SizedBox(height: 8),
          pw.Text('Purchase Date: $formattedDate'),

          pw.SizedBox(height: 25),

          pw.TableHelper.fromTextArray(
            headers: ['Product', 'Quantity', 'Purchase Price', 'Total'],
            data: purchase.items.map((item) {
              return [
                item.productName,
                item.quantity.toString(),
                'INR ${item.purchasePrice.toStringAsFixed(2)}',
                'INR ${item.totalPrice.toStringAsFixed(2)}',
              ];
            }).toList(),
            headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
            cellAlignment: pw.Alignment.centerLeft,
            cellPadding: const pw.EdgeInsets.all(8),
          ),

          pw.SizedBox(height: 25),

          pw.Align(
            alignment: pw.Alignment.centerRight,
            child: pw.Text(
              'TOTAL PURCHASE: INR ${purchase.totalAmount.toStringAsFixed(2)}',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ),

          pw.SizedBox(height: 35),

          pw.Center(
            child: pw.Text(
              'Thank you!',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold),
            ),
          ),
        ],
      ),
    );

    return pdf.save();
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
                                crossAxisAlignment: CrossAxisAlignment.start,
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
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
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

                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await Printing.layoutPdf(
                            onLayout: _generatePurchasePdf,
                          );
                        },
                        icon: const Icon(Icons.print),
                        label: const Text('Print'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: previewGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          final bytes = await _generatePurchasePdf(
                            PdfPageFormat.a4,
                          );

                          await Printing.sharePdf(
                            bytes: bytes,
                            filename: 'purchase_${purchase.purchaseId}.pdf',
                          );
                        },
                        icon: const Icon(Icons.share),
                        label: const Text('Share PDF'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: previewGreen,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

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
