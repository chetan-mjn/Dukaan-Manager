
import 'package:material_ui/material_ui.dart';
import '../../models/purchase_item.dart';

const Color purchaseGreen = Color(0xFF214D3D);
const Color purchaseCream = Color(0xFFF7F7EF);
const Color purchaseSage = Color(0xFFDCE9D9);

class PurchaseScreen extends StatefulWidget {
  const PurchaseScreen({super.key});

  @override
  State<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends State<PurchaseScreen> {
  DateTime _purchaseDate = DateTime.now();

  String? _selectedSupplierId;

  final List<Map<String, String>> _suppliers = [
    {'id': 'S001', 'name': 'ABC Wholesale'},
    {'id': 'S002', 'name': 'Fresh Suppliers'},
    {'id': 'S003', 'name': 'City Distributors'},
  ];

  final List<Map<String, dynamic>> _products = [
    {'id': 'P001', 'name': 'Rice', 'price': 48.0},
    {'id': 'P002', 'name': 'Sugar', 'price': 38.0},
    {'id': 'P003', 'name': 'Wheat Flour', 'price': 32.0},
    {'id': 'P004', 'name': 'Cooking Oil', 'price': 130.0},
  ];

  final List<PurchaseItem> _purchaseItems = [];

  double get purchaseTotal {
    return _purchaseItems.fold(
      0,
      (sum, item) => sum + item.totalPrice,
    );
  }

  String formatPrice(double amount) {
    return '₹${amount.toStringAsFixed(2)}';
  }

  String get formattedDate {
    return '${_purchaseDate.day.toString().padLeft(2, '0')}/'
        '${_purchaseDate.month.toString().padLeft(2, '0')}/'
        '${_purchaseDate.year}';
  }

  Future<void> selectPurchaseDate() async {
    final selectedDate = await showDatePicker(
      context: context,
      initialDate: _purchaseDate,
      firstDate: DateTime(2020),
      lastDate: DateTime(2100),
    );

    if (selectedDate != null) {
      setState(() {
        _purchaseDate = selectedDate;
      });
    }
  }

  void addProduct(Map<String, dynamic> product) {
    setState(() {
      final index = _purchaseItems.indexWhere(
        (item) => item.productId == product['id'],
      );

      if (index != -1) {
        final oldItem = _purchaseItems[index];

        _purchaseItems[index] = PurchaseItem(
          productId: oldItem.productId,
          productName: oldItem.productName,
          quantity: oldItem.quantity + 1,
          purchasePrice: oldItem.purchasePrice,
        );
      } else {
        _purchaseItems.add(
          PurchaseItem(
            productId: product['id'],
            productName: product['name'],
            quantity: 1,
            purchasePrice: product['price'],
          ),
        );
      }
    });
  }

  void changeQuantity(int index, double change) {
    setState(() {
      final oldItem = _purchaseItems[index];
      final newQuantity = oldItem.quantity + change;

      if (newQuantity <= 0) {
        _purchaseItems.removeAt(index);
      } else {
        _purchaseItems[index] = PurchaseItem(
          productId: oldItem.productId,
          productName: oldItem.productName,
          quantity: newQuantity,
          purchasePrice: oldItem.purchasePrice,
        );
      }
    });
  }

  void savePurchase() {
    if (_selectedSupplierId == null || _purchaseItems.isEmpty) {
      return;
    }

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          'Demo only: purchase is not saved to the backend yet.',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: purchaseCream,
      appBar: AppBar(
        backgroundColor: purchaseGreen,
        foregroundColor: Colors.white,
        title: const Text(
          'New Purchase',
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
                  'Create Purchase',
                  style: TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: purchaseGreen,
                  ),
                ),
                const SizedBox(height: 5),
                const Text(
                  'Record products purchased from your suppliers.',
                  style: TextStyle(color: Colors.black54),
                ),
                const SizedBox(height: 24),

                // Supplier selection
                const Text(
                  'SUPPLIER DETAILS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: purchaseGreen,
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DropdownButtonFormField<String>(
                        initialValue: _selectedSupplierId,
                        decoration: InputDecoration(
                          labelText: 'Select Supplier',
                          filled: true,
                          fillColor: purchaseCream,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(12),
                            borderSide: BorderSide.none,
                          ),
                        ),
                        items: _suppliers.map((supplier) {
                          return DropdownMenuItem<String>(
                            value: supplier['id'],
                            child: Text(supplier['name']!),
                          );
                        }).toList(),
                        onChanged: (value) {
                          setState(() {
                            _selectedSupplierId = value;
                          });
                        },
                      ),
                      const SizedBox(height: 16),

                      // Purchase date
                      InkWell(
                        onTap: selectPurchaseDate,
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: purchaseCream,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.calendar_month,
                                color: purchaseGreen,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'Purchase Date',
                                      style: TextStyle(
                                        color: Colors.black54,
                                        fontSize: 12,
                                      ),
                                    ),
                                    Text(
                                      formattedDate,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const Icon(
                                Icons.edit_calendar,
                                color: purchaseGreen,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Product selection
                const Text(
                  'ADD PRODUCTS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: purchaseGreen,
                  ),
                ),
                const SizedBox(height: 12),

                SizedBox(
                  height: 125,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    itemCount: _products.length,
                    separatorBuilder: (_, _) =>
                        const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      final product = _products[index];

                      return Container(
                        width: 155,
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: purchaseSage),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product['name'],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: purchaseGreen,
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
                                  backgroundColor: purchaseGreen,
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

                const SizedBox(height: 24),

                // Purchase items
                const Text(
                  'PURCHASE ITEMS',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: purchaseGreen,
                  ),
                ),
                const SizedBox(height: 12),

                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: _purchaseItems.isEmpty
                      ? const Padding(
                          padding: EdgeInsets.all(20),
                          child: Center(
                            child: Text(
                              'No products added yet.',
                            ),
                          ),
                        )
                      : Column(
                          children: [
                            for (int i = 0;
                                i < _purchaseItems.length;
                                i++) ...[
                              Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _purchaseItems[i].productName,
                                          style: const TextStyle(
                                            fontWeight: FontWeight.bold,
                                            color: purchaseGreen,
                                          ),
                                        ),
                                        Text(
                                          '${formatPrice(_purchaseItems[i].purchasePrice)} per unit',
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.black54,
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
                                    color: purchaseGreen,
                                  ),
                                  Text(
                                    _purchaseItems[i]
                                        .quantity
                                        .toStringAsFixed(0),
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
                                    color: purchaseGreen,
                                  ),
                                  Text(
                                    formatPrice(
                                      _purchaseItems[i].totalPrice,
                                    ),
                                    style: const TextStyle(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                              if (i != _purchaseItems.length - 1)
                                const Divider(),
                            ],
                          ],
                        ),
                ),

                const SizedBox(height: 24),

                // Purchase summary
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: purchaseSage,
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'PURCHASE SUMMARY',
                        style: TextStyle(
                          fontWeight: FontWeight.bold,
                          color: purchaseGreen,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total Items'),
                          Text(
                            '${_purchaseItems.length}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                      const Divider(color: purchaseGreen),
                      Row(
                        mainAxisAlignment:
                            MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Purchase Total',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: purchaseGreen,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            formatPrice(purchaseTotal),
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              color: purchaseGreen,
                              fontSize: 19,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 24),

                // Save purchase
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton.icon(
                    onPressed:
                        _selectedSupplierId == null ||
                                _purchaseItems.isEmpty
                            ? null
                            : savePurchase,
                    icon: const Icon(Icons.save),
                    label: const Text(
                      'Save Purchase',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: purchaseGreen,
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
}
