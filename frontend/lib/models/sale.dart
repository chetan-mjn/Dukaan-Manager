import 'sale_item.dart';

class Sale {
  final String saleId;
  final List<SaleItem> items;
  final DateTime saleDate;
  final double discount;

  Sale({
    required this.saleId,
    required this.items,
    required this.saleDate,
    this.discount = 0,
  });

  double get subtotal {
    return items.fold(0, (sum, item) => sum + item.totalPrice);
  }

  double get totalAmount {
    return subtotal - discount;
  }
}
