import 'purchase_item.dart';

class Purchase {
  final String purchaseId;
  final String supplierId;
  final List<PurchaseItem> items;
  final DateTime purchaseDate;

  Purchase({
    required this.purchaseId,
    required this.supplierId,
    required this.items,
    required this.purchaseDate,
  });

  double get totalAmount {
    return items.fold(0, (sum, item) => sum + item.totalPrice);
  }
}
