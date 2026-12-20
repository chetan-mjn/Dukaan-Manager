
import 'package:material_ui/material_ui.dart';

import '../../models/sale_item.dart';
import '../../models/sale.dart';
import '../../services/product_api_service.dart';
import 'invoice_preview_screen.dart';

const Color forestGreen = Color(0xFF214D3D);
const Color warmCream = Color(0xFFF7F7EF);
const Color sageGreen = Color(0xFFDCE9D9);
const Color softGold = Color(0xFFF2E6BD);

class SalesScreen extends StatefulWidget {
  final String token;

  const SalesScreen({
    super.key,
    required this.token,
  });

  @override
  State<SalesScreen> createState() => _SalesScreenState();
}

class _SalesScreenState extends State<SalesScreen> {
  final ProductApiService _productApiService = ProductApiService();

  final TextEditingController _discountController =
      TextEditingController(text: '0');

  final TextEditingController _searchController =
      TextEditingController();

  final List<Map<String, dynamic>> _products = [];

  final List<SaleItem> _cart = [];

  bool _isLoading = true;
  String? _productError;

  @override
  void initState() {
    super.initState();
    _loadProducts();
  }

  Future<void> _loadProducts() async {
    try {
      final products = await _productApiService.fetchProducts(
        token: widget.token,
      );

      if (!mounted) return;

      setState(() {
        _products.clear();

        
for (final product in products) {
  final price = double.tryParse(
    product['selling_price'].toString(),
  );

  if (price == null) {
    throw FormatException(
      'Invalid selling price for ${product['name']}',
    );
  }

  _products.add({
    'id': product['id'].toString(),
    'name': product['name'].toString(),
    'price': price,
  });
}


        _isLoading = false;
        _productError = null;
      });
    } catch (error) {
      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _productError = error.toString();
      });
    }
  }

  List<Map<String, dynamic>> get _filteredProducts {
    final query = _searchController.text.trim().toLowerCase();

    if (query.isEmpty) {
      return _products;
    }

    return _products.where((product) {
      final name = product['name'].toString().toLowerCase();
      final id = product['id'].toString().toLowerCase();

      return name.contains(query) || id.contains(query);
    }).toList();
  }

  double get subtotal {
    return _cart.fold(
      0,
      (sum, item) => sum + item.totalPrice,
    );
  }

  String? get discountError {
    final input = _discountController.text.trim();

    if (input.isEmpty) {
      return null;
    }

    final enteredDiscount = double.tryParse(input);

    if (enteredDiscount == null || !enteredDiscount.isFinite) {
      return 'Please enter a valid discount.';
    }

    if (enteredDiscount < 0) {
      return 'Discount cannot be negative.';
    }

    if (enteredDiscount > subtotal) {
      return 'Discount cannot exceed the subtotal.';
    }

    return null;
  }

  double get discount {
    if (discountError != null) {
      return 0;
    }

    return double.tryParse(_discountController.text.trim()) ?? 0;
  }

  double get grandTotal => subtotal - discount;

  String formatPrice(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  void addProduct(Map<String, dynamic> product) {
    setState(() {
      final index = _cart.indexWhere(
        (item) => item.productId == product['id'],
      );

      if (index != -1) {
        final oldItem = _cart[index];

        _cart[index] = SaleItem(
          productId: oldItem.productId,
          productName: oldItem.productName,
          quantity: oldItem.quantity + 1,
          unitPrice: oldItem.unitPrice,
        );
      } else {
        _cart.add(
          SaleItem(
            productId: product['id'].toString(),
            productName: product['name'].toString(),
            quantity: 1,
            unitPrice: (product['price'] as num).toDouble(),
          ),
        );
      }
    });
  }

  void changeQuantity(int index, double change) {
    setState(() {
      final oldItem = _cart[index];
      final newQuantity = oldItem.quantity + change;

      if (newQuantity <= 0) {
        _cart.removeAt(index);
      } else {
        _cart[index] = SaleItem(
          productId: oldItem.productId,
          productName: oldItem.productName,
          quantity: newQuantity,
          unitPrice: oldItem.unitPrice,
        );
      }
    });
  }

  @override
  void dispose() {
    _discountController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: warmCream,
      appBar: AppBar(
        backgroundColor: forestGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'New Sale',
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
                const Text(
                  'Create a Bill',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: forestGreen,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Add products and prepare your customer bill.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),

                const Text(
                  'ADD PRODUCTS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: forestGreen,
                  ),
                ),
                const SizedBox(height: 12),

                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Search products by name or ID...',
                    prefixIcon: const Icon(
                      Icons.search,
                      color: forestGreen,
                    ),
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: sageGreen),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(color: sageGreen),
                    ),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.close),
                            onPressed: () {
                              setState(() {
                                _searchController.clear();
                              });
                            },
                          )
                        : null,
                  ),
                  onChanged: (_) => setState(() {}),
                ),

                const SizedBox(height: 12),

                if (_isLoading)
                  const SizedBox(
                    height: 125,
                    child: Center(
                      child: CircularProgressIndicator(
                        color: forestGreen,
                      ),
                    ),
                  )
                else if (_productError != null)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: sageGreen),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.error_outline,
                          color: Colors.red,
                        ),
                        const SizedBox(height: 8),
                        const Text('Unable to load products.'),
                        const SizedBox(height: 8),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _productError = null;
                            });
                            _loadProducts();
                          },
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  )
                else if (_filteredProducts.isEmpty)
                  Container(
                    height: 125,
                    width: double.infinity,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: sageGreen),
                    ),
                    child: const Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.search_off,
                          size: 32,
                          color: forestGreen,
                        ),
                        SizedBox(height: 8),
                        Text(
                          'No products found',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            color: forestGreen,
                          ),
                        ),
                        Text(
                          'Try another product name or ID.',
                          style: TextStyle(
                            color: Colors.black54,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  SizedBox(
                    height: 125,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      itemCount: _filteredProducts.length,
                      separatorBuilder: (_, _) =>
                          const SizedBox(width: 12),
                      itemBuilder: (context, index) {
                        final product = _filteredProducts[index];

                        return Container(
                          width: 155,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: sageGreen),
                          ),
                          child: Column(
                            crossAxisAlignment:
                                CrossAxisAlignment.start,
                            children: [
                              Text(
                                product['name'],
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: forestGreen,
                                ),
                              ),
                              const Spacer(),
                              Text(formatPrice(product['price'])),
                              const Spacer(),
                              SizedBox(
                                width: double.infinity,
                                height: 32,
                                child: ElevatedButton(
                                  onPressed: () => addProduct(product),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: forestGreen,
                                    foregroundColor: Colors.white,
                                    padding: EdgeInsets.zero,
                                  ),
                                  child: const Text('Add +'),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),

                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: _cart.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text('No products added yet.'),
                          ),
                        )
                      : Column(
                          children: [
                            for (int i = 0; i < _cart.length; i++) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _cart[i].productName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: forestGreen,
                                          ),
                                        ),
                                        Text(
                                          '${formatPrice(_cart[i].unitPrice)} each',
                                          style: const TextStyle(
                                            color: Colors.black54,
                                            fontSize: 12,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        changeQuantity(i, -1),
                                    icon: const Icon(
                                      Icons.remove_circle_outline,
                                    ),
                                    color: forestGreen,
                                  ),
                                  Text(
                                    _cart[i].quantity.toStringAsFixed(0),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: () =>
                                        changeQuantity(i, 1),
                                    icon: const Icon(
                                      Icons.add_circle_outline,
                                    ),
                                    color: forestGreen,
                                  ),
                                  Text(
                                    formatPrice(_cart[i].totalPrice),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (i != _cart.length - 1)
                                const Divider(),
                            ],
                          ],
                        ),
                ),

                const SizedBox(height: 24),

                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: sageGreen,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'BILL SUMMARY',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: forestGreen,
                        ),
                      ),
                      const SizedBox(height: 16),
                      summaryRow('Subtotal', formatPrice(subtotal)),
                      const SizedBox(height: 12),
                      const Text(
                        'Discount (₹)',
                        style: TextStyle(fontWeight: FontWeight.w500),
                      ),
                      const SizedBox(height: 6),
                      TextField(
                        controller: _discountController,
                        keyboardType:
                            const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          hintText: 'Enter discount',
                          errorText: discountError,
                          filled: true,
                          fillColor: Colors.white,
                          contentPadding:
                              const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 10,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                      const SizedBox(height: 16),
                      const Divider(color: forestGreen),
                      summaryRow(
                        'Grand Total',
                        formatPrice(grandTotal),
                        bold: true,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed: _cart.isEmpty || discountError != null
                        ? null
                        : () {
                            final sale = Sale(
                              saleId:
                                  'INV-${DateTime.now().millisecondsSinceEpoch}',
                              items: List<SaleItem>.from(_cart),
                              saleDate: DateTime.now(),
                              discount: discount,
                            );

                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) =>
                                    InvoicePreviewScreen(
                                  sale: sale,
                                ),
                              ),
                            );
                          },
                    icon: const Icon(Icons.receipt_long),
                    label: const Text(
                      'Complete Sale',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: forestGreen,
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

  Widget summaryRow(
    String label,
    String value, {
    bool bold = false,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            fontWeight: bold ? FontWeight.bold : FontWeight.normal,
            fontSize: bold ? 17 : 14,
            color: forestGreen,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: bold ? 19 : 14,
            color: forestGreen,
          ),
        ),
      ],
    );
  }
}
