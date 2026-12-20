class SaleItem {
  final String productId;
  final String productName;
  final double quantity;
  final double unitPrice;

  SaleItem({
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.unitPrice,
  });

  double get totalPrice => quantity * unitPrice;
}
