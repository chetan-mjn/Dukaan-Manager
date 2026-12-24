class Category {
  const Category({
    required this.id,
    required this.shopId,
    required this.name,
    required this.createdAt,
  });

  final int id;
  final int shopId;
  final String name;
  final DateTime createdAt;

  factory Category.fromJson(Map<String, dynamic> json) => Category(
    id: _requiredInt(json, 'id'),
    shopId: _requiredInt(json, 'shop_id'),
    name: _requiredString(json, 'name'),
    createdAt: DateTime.parse(_requiredString(json, 'created_at')),
  );
}

class Product {
  const Product({
    required this.id,
    required this.shopId,
    required this.categoryId,
    required this.name,
    required this.barcode,
    required this.sellingPrice,
    required this.purchasePrice,
    required this.unit,
    required this.isActive,
    required this.createdAt,
    required this.updatedAt,
    this.productCode,
    this.brand,
    this.mrp,
    this.minimumStockLevel,
    this.openingStock,
    this.gstRate,
    this.imageUrl,
  });

  final int id;
  final int shopId;
  final int? categoryId;
  final String name;
  final String? barcode;
  final String sellingPrice;
  final String? purchasePrice;
  final String unit;
  final bool isActive;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? productCode;
  final String? brand;
  final String? mrp;
  final String? minimumStockLevel;
  final String? openingStock;
  final String? gstRate;
  final String? imageUrl;

  factory Product.fromJson(Map<String, dynamic> json) => Product(
    id: _requiredInt(json, 'id'),
    shopId: _requiredInt(json, 'shop_id'),
    categoryId: json['category_id'] as int?,
    name: _requiredString(json, 'name'),
    barcode: json['barcode'] as String?,
    sellingPrice: _requiredDecimal(json, 'selling_price'),
    purchasePrice: json['purchase_price'] == null
        ? null
        : _requiredDecimal(json, 'purchase_price'),
    unit: _requiredString(json, 'unit'),
    isActive: json['is_active'] as bool? ?? true,
    createdAt: DateTime.parse(_requiredString(json, 'created_at')),
    updatedAt: DateTime.parse(_requiredString(json, 'updated_at')),
    productCode: json['product_code'] as String?,
    brand: json['brand'] as String?,
    mrp: json['mrp'] == null ? null : _requiredDecimal(json, 'mrp'),
    minimumStockLevel: json['minimum_stock_level'] == null
        ? null
        : _requiredDecimal(json, 'minimum_stock_level'),
    openingStock: json['opening_stock'] == null
        ? null
        : _requiredDecimal(json, 'opening_stock'),
    gstRate: json['gst_rate'] == null
        ? null
        : _requiredDecimal(json, 'gst_rate'),
    imageUrl: json['image_url'] as String?,
  );
}

class ProductPage {
  const ProductPage({
    required this.items,
    required this.total,
    required this.offset,
    required this.limit,
  });

  final List<Product> items;
  final int total;
  final int offset;
  final int limit;

  factory ProductPage.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw const FormatException('Expected product list from server');
    }
    return ProductPage(
      items: rawItems
          .map((item) => Product.fromJson(_object(item)))
          .toList(growable: false),
      total: _requiredInt(json, 'total'),
      offset: _requiredInt(json, 'offset'),
      limit: _requiredInt(json, 'limit'),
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

String _requiredString(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String) return value;
  throw FormatException('Expected string field: $key');
}

String _requiredDecimal(Map<String, dynamic> json, String key) {
  final value = json[key];
  if (value is String || value is num) return value.toString();
  throw FormatException('Expected decimal field: $key');
}
