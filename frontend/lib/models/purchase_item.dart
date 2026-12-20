class PurchaseItem {
  final String productId;
  final String productName;
  final double quantity;
  final double purchasePrice;

  PurchaseItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.purchasePrice,
  });

  double get totalPrice => quantity * purchasePrice;
}
