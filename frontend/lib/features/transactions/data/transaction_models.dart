enum TransactionKind { purchase, sale }

extension TransactionKindFields on TransactionKind {
  String get endpoint =>
      this == TransactionKind.purchase ? '/api/v1/purchases' : '/api/v1/sales';

  String get partyField =>
      this == TransactionKind.purchase ? 'supplier' : 'customer';

  String get dateField =>
      this == TransactionKind.purchase ? 'purchase_date' : 'sale_date';

  String get quantityField =>
      this == TransactionKind.purchase ? 'purchase_qty' : 'sale_qty';

  String get rateField =>
      this == TransactionKind.purchase ? 'purchase_rate' : 'sale_rate';

  String get amountField =>
      this == TransactionKind.purchase ? 'purchase_amt' : 'sale_amt';

  String get partyLabel =>
      this == TransactionKind.purchase ? 'Supplier' : 'Customer';

  String get title => this == TransactionKind.purchase ? 'Purchases' : 'Sales';

  String get singularTitle =>
      this == TransactionKind.purchase ? 'Purchase' : 'Sale';
}

class TransactionLine {
  const TransactionLine({
    required this.id,
    required this.productId,
    required this.productName,
    required this.quantity,
    required this.rate,
    required this.amount,
    this.discountPercent,
    this.taxRate,
    this.discountAmount,
    this.taxAmount,
  });

  final int id;
  final int? productId;
  final String? productName;
  final num? quantity;
  final num? rate;
  final String? amount;
  final String? discountPercent;
  final String? taxRate;
  final String? discountAmount;
  final String? taxAmount;

  factory TransactionLine.fromJson(
    Map<String, dynamic> json,
    TransactionKind kind,
  ) {
    final amount = json[kind.amountField];
    return TransactionLine(
      id: _requiredInt(json, 'id'),
      productId: _optionalInt(json, 'product_id'),
      productName: json['product_name'] as String?,
      quantity: _optionalNum(json, kind.quantityField),
      rate: _optionalNum(json, kind.rateField),
      amount: amount == null ? null : _decimalString(amount, kind.amountField),
      discountPercent: json['discount_percent'] == null
          ? null
          : _decimalString(json['discount_percent'], 'discount_percent'),
      taxRate: json['tax_rate'] == null
          ? null
          : _decimalString(json['tax_rate'], 'tax_rate'),
      discountAmount: json['discount_amount'] == null
          ? null
          : _decimalString(json['discount_amount'], 'discount_amount'),
      taxAmount: json['tax_amount'] == null
          ? null
          : _decimalString(json['tax_amount'], 'tax_amount'),
    );
  }
}

class ShopTransaction {
  const ShopTransaction({
    required this.id,
    required this.party,
    required this.date,
    required this.total,
    required this.cancelledAt,
    required this.cancellationReason,
    required this.lines,
    this.billNumber,
    this.dueDate,
    this.amountReceived,
    this.balanceDue,
  });

  final int id;
  final String? party;
  final DateTime? date;
  final String? total;
  final DateTime? cancelledAt;
  final String? cancellationReason;
  final List<TransactionLine> lines;
  final String? billNumber;
  final DateTime? dueDate;
  final String? amountReceived;
  final String? balanceDue;

  factory ShopTransaction.fromJson(
    Map<String, dynamic> json,
    TransactionKind kind,
  ) {
    final rawLines = json['children'];
    if (rawLines is! List) {
      throw const FormatException('Expected transaction line list');
    }
    final total = json['total'];
    final dateValue = json[kind.dateField];
    return ShopTransaction(
      id: _requiredInt(json, 'id'),
      party: json[kind.partyField] as String?,
      date: dateValue == null
          ? null
          : DateTime.parse(_requiredString(json, kind.dateField)),
      total: total == null ? null : _decimalString(total, 'total'),
      cancelledAt: json['cancelled_at'] == null
          ? null
          : DateTime.parse(_requiredString(json, 'cancelled_at')),
      cancellationReason: json['cancellation_reason'] as String?,
      lines: rawLines
          .map((line) => TransactionLine.fromJson(_object(line), kind))
          .toList(growable: false),
      billNumber: json['bill_number'] as String?,
      dueDate: json['due_date'] == null
          ? null
          : DateTime.parse(_requiredString(json, 'due_date')),
      amountReceived: json['amount_received'] == null
          ? null
          : _decimalString(json['amount_received'], 'amount_received'),
      balanceDue: json['balance_due'] == null
          ? null
          : _decimalString(json['balance_due'], 'balance_due'),
    );
  }
}

class TransactionPage {
  const TransactionPage({required this.items, required this.total});

  final List<ShopTransaction> items;
  final int total;

  factory TransactionPage.fromJson(
    Map<String, dynamic> json,
    TransactionKind kind,
  ) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Expected transaction list');
    }
    return TransactionPage(
      items: rawItems
          .map((item) => ShopTransaction.fromJson(_object(item), kind))
          .toList(growable: false),
      total: _requiredInt(json, 'total'),
    );
  }
}

class StockItem {
  const StockItem({
    required this.productId,
    required this.productName,
    required this.categoryId,
    required this.categoryName,
    required this.barcode,
    required this.unit,
    required this.isActive,
    required this.sellingPrice,
    required this.purchasePrice,
    required this.totalPurchaseQty,
    required this.totalSaleQty,
    required this.balanceStock,
    required this.productCode,
    required this.brand,
    required this.openingStock,
    required this.minimumStockLevel,
    required this.adjustmentQty,
    required this.isLowStock,
  });

  final int productId;
  final String productName;
  final int? categoryId;
  final String? categoryName;
  final String? barcode;
  final String unit;
  final bool isActive;
  final String sellingPrice;
  final String? purchasePrice;
  final String totalPurchaseQty;
  final String totalSaleQty;
  final String balanceStock;
  final String? productCode;
  final String? brand;
  final String openingStock;
  final String minimumStockLevel;
  final String adjustmentQty;
  final bool isLowStock;

  factory StockItem.fromJson(Map<String, dynamic> json) => StockItem(
    productId: _requiredInt(json, 'product_id'),
    productName: _requiredString(json, 'product_name'),
    categoryId: _optionalInt(json, 'category_id'),
    categoryName: json['category_name'] as String?,
    barcode: json['barcode'] as String?,
    unit: _requiredString(json, 'unit'),
    isActive: json['is_active'] as bool? ?? true,
    sellingPrice: _decimalString(json['selling_price'], 'selling_price'),
    purchasePrice: json['purchase_price'] == null
        ? null
        : _decimalString(json['purchase_price'], 'purchase_price'),
    totalPurchaseQty: _decimalString(json['total_purchase_qty'], 'total_purchase_qty'),
    totalSaleQty: _decimalString(json['total_sale_qty'], 'total_sale_qty'),
    balanceStock: _decimalString(json['balance_stock'], 'balance_stock'),
    productCode: json['product_code'] as String?,
    brand: json['brand'] as String?,
    openingStock: json['opening_stock'] == null
        ? '0'
        : _decimalString(json['opening_stock'], 'opening_stock'),
    minimumStockLevel: json['minimum_stock_level'] == null
        ? '0'
        : _decimalString(json['minimum_stock_level'], 'minimum_stock_level'),
    adjustmentQty: json['adjustment_qty'] == null
        ? '0'
        : _decimalString(json['adjustment_qty'], 'adjustment_qty'),
    isLowStock: json['is_low_stock'] as bool? ?? false,
  );
}

class StockPage {
  const StockPage({required this.items, required this.total});

  final List<StockItem> items;
  final int total;

  factory StockPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Expected stock list');
    }
    return StockPage(
      items: rawItems
          .map((item) => StockItem.fromJson(_object(item)))
          .toList(growable: false),
      total: _requiredInt(json, 'total'),
    );
  }
}

Map<String, dynamic> _object(Object? value) {
  if (value is Map<String, dynamic>) return value;
  if (value is Map) {
    return value.map((key, value) {
      if (key is! String) {
        throw const FormatException('Invalid response object');
      }
      return MapEntry(key, value);
    });
  }
  throw const FormatException('Invalid response from server');
}

int _requiredInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is int) return value;
  throw FormatException('Expected integer field: $key');
}

int? _optionalInt(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is int) return value;
  throw FormatException('Expected integer field: $key');
}

num? _optionalNum(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value == null) return null;
  if (value is num) return value;
  if (value is String) return num.tryParse(value);
  throw FormatException('Expected decimal field: $key');
}

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Expected string field: $key');
}

String _decimalString(Object value, String key) {
  if (value is String || value is num) return value.toString();
  throw FormatException('Expected decimal field: $key');
}
