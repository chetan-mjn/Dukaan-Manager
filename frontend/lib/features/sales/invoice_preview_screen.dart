
import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../models/sale.dart';

const Color invoiceGreen = Color(0xFF214D3D);
const Color invoiceCream = Color(0xFFF7F7EF);
const Color invoiceSage = Color(0xFFDCE9D9);

class InvoicePreviewScreen extends StatefulWidget {
  final Sale sale;
  final String shopName;
  final String shopAddress;
  final String shopPhone;
  final String? customerName;

  const InvoicePreviewScreen({
    super.key,
    required this.sale,
    this.shopName = 'Dukaan Manager',
    this.shopAddress = 'Shop address to be configured',
    this.shopPhone = 'Contact number to be configured',
    this.customerName,
  });

  @override
  State<InvoicePreviewScreen> createState() =>
      _InvoicePreviewScreenState();
}

class _InvoicePreviewScreenState
    extends State<InvoicePreviewScreen> {
  final TextEditingController _taxController =
      TextEditingController(text: '0');

  final TextEditingController _receivedController =
      TextEditingController(text: '0');

  double get subtotal => widget.sale.subtotal;

  double get discount {
    return widget.sale.discount.clamp(0, subtotal).toDouble();
  }

  double get taxableAmount {
    return math.max(0, subtotal - discount).toDouble();
  }

  double get taxRate {
    final value = double.tryParse(_taxController.text) ?? 0;
    return value.clamp(0, 100).toDouble();
  }

  double roundCurrency(double amount) {
    return (amount * 100).roundToDouble() / 100;
  }

  double get taxAmount {
    return roundCurrency(taxableAmount * taxRate / 100);
  }

  double get grandTotal {
    return roundCurrency(taxableAmount + taxAmount);
  }

  double get amountReceived {
    final value =
        double.tryParse(_receivedController.text) ?? 0;
    return math.max(0, value).toDouble();
  }

  double get balanceDue {
    return roundCurrency(
      math.max(0, grandTotal - amountReceived).toDouble(),
    );
  }

  double get changeDue {
    return roundCurrency(
      math.max(0, amountReceived - grandTotal).toDouble(),
    );
  }

  String formatPrice(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  String get invoiceDate {
    final date = widget.sale.saleDate;

    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}/'
        '${date.year}';
  }

  @override
  void dispose() {
    _taxController.dispose();
    _receivedController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: invoiceCream,
      appBar: AppBar(
        backgroundColor: invoiceGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'Invoice Preview',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 700),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Shop details
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: invoiceGreen,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.shopName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 23,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.shopAddress,
                        style: const TextStyle(color: Colors.white70),
                      ),
                      Text(
                        widget.shopPhone,
                        style: const TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Invoice identification
                const Text(
                  'INVOICE DETAILS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: invoiceGreen,
                  ),
                ),
                const SizedBox(height: 12),

                invoiceCard(
                  children: [
                    detailRow('Invoice Reference', widget.sale.saleId),
                    detailRow('Invoice Date', invoiceDate),
                  ],
                ),

                const SizedBox(height: 20),

                // Customer details
                const Text(
                  'CUSTOMER DETAILS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: invoiceGreen,
                  ),
                ),
                const SizedBox(height: 12),

                invoiceCard(
                  children: [
                    detailRow(
                      'Customer',
                      widget.customerName ?? 'Walk-in Customer',
                    ),
                  ],
                ),

                const SizedBox(height: 20),

                // Product details
                const Text(
                  'ITEM BREAKDOWN',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: invoiceGreen,
                  ),
                ),
                const SizedBox(height: 12),

                invoiceCard(
                  children: [
                    for (int i = 0;
                        i < widget.sale.items.length;
                        i++) ...[
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment:
                                  CrossAxisAlignment.start,
                              children: [
                                Text(
                                  widget.sale.items[i].productName,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    color: invoiceGreen,
                                  ),
                                ),
                                Text(
                                  '${widget.sale.items[i].quantity} × '
                                  '${formatPrice(widget.sale.items[i].unitPrice)}',
                                  style: const TextStyle(
                                    fontSize: 12,
                                    color: Colors.black54,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Text(
                            formatPrice(
                              widget.sale.items[i].totalPrice,
                            ),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      if (i != widget.sale.items.length - 1)
                        const Divider(height: 22),
                    ],
                  ],
                ),

                const SizedBox(height: 20),

                // Invoice calculation
                const Text(
                  'PAYMENT SUMMARY',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: invoiceGreen,
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: invoiceSage,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      detailRow('Subtotal', formatPrice(subtotal)),
                      const SizedBox(height: 12),
                      detailRow('Discount', '- ${formatPrice(discount)}'),
                      const Divider(color: invoiceGreen),

                      detailRow(
                        'Taxable Amount',
                        formatPrice(taxableAmount),
                      ),
                      const SizedBox(height: 14),

                      const Text(
                        'Tax Rate (%)',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: invoiceGreen,
                        ),
                      ),
                      const SizedBox(height: 6),

                      TextField(
                        controller: _taxController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: inputDecoration(
                          'Enter configured tax rate',
                          suffix: '%',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),

                      const SizedBox(height: 12),
                      detailRow('Tax Amount', formatPrice(taxAmount)),
                      const Divider(color: invoiceGreen),

                      detailRow(
                        'Grand Total',
                        formatPrice(grandTotal),
                        bold: true,
                      ),

                      const SizedBox(height: 18),

                      const Text(
                        'Amount Received (₹)',
                        style: TextStyle(
                          fontWeight: FontWeight.w500,
                          color: invoiceGreen,
                        ),
                      ),
                      const SizedBox(height: 6),

                      TextField(
                        controller: _receivedController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: inputDecoration(
                          'Enter amount received',
                        ),
                        onChanged: (_) => setState(() {}),
                      ),

                      const SizedBox(height: 14),
                      const Divider(color: invoiceGreen),

                      detailRow(
                        'Balance Due',
                        formatPrice(balanceDue),
                        bold: true,
                      ),

                      if (changeDue > 0) ...[
                        const SizedBox(height: 10),
                        detailRow(
                          'Change to Return',
                          formatPrice(changeDue),
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                // Preview disclaimer
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        Icons.info_outline,
                        color: invoiceGreen,
                      ),
                      SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Invoice preview only. This invoice has not '
                          'been saved to the backend.',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 20),

                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton.icon(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.arrow_back),
                    label: const Text('Back to Sales'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: invoiceGreen,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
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

  Widget invoiceCard({required List<Widget> children}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: children,
      ),
    );
  }

  Widget detailRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              color: invoiceGreen,
              fontSize: bold ? 16 : 14,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: invoiceGreen,
            fontSize: bold ? 18 : 14,
          ),
        ),
      ],
    );
  }

  InputDecoration inputDecoration(
    String hint, {
    String? suffix,
  }) {
    return InputDecoration(
      hintText: hint,
      suffixText: suffix,
      filled: true,
      fillColor: Colors.white,
      contentPadding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 12,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide.none,
      ),
    );
  }
}
