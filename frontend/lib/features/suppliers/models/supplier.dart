/// Supplier domain model.
/// TEMPORARY: All JSON field names and integer-paise money fields must be
/// confirmed with Intern 3's FastAPI Pydantic schemas.
class Supplier {
  const Supplier({
    required this.id,
    required this.shopId,
    required this.name,
    this.contactPerson,
    required this.mobile,
    this.address,
    this.gstin,
    this.openingBalancePaise = 0,
    this.totalPurchasesPaise = 0,
    this.totalPaymentsMadePaise = 0,
    this.currentOutstandingPaise = 0,
    this.lastTransactionDate,
    this.remarks,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id; // TEMPORARY
  final String shopId; // TEMPORARY
  final String name; // TEMPORARY
  final String? contactPerson; // TEMPORARY
  final String mobile; // TEMPORARY
  final String? address; // TEMPORARY
  final String? gstin; // TEMPORARY
  final int openingBalancePaise; // TEMPORARY (integer paise)
  final int totalPurchasesPaise; // TEMPORARY (integer paise)
  final int totalPaymentsMadePaise; // TEMPORARY (integer paise)
  final int currentOutstandingPaise; // TEMPORARY (integer paise)
  final DateTime? lastTransactionDate; // TEMPORARY
  final String? remarks; // TEMPORARY
  final bool isActive; // TEMPORARY
  final DateTime? createdAt; // TEMPORARY
  final DateTime? updatedAt; // TEMPORARY

  Supplier copyWith({
    String? id,
    String? shopId,
    String? name,
    String? contactPerson,
    String? mobile,
    String? address,
    String? gstin,
    int? openingBalancePaise,
    int? totalPurchasesPaise,
    int? totalPaymentsMadePaise,
    int? currentOutstandingPaise,
    DateTime? lastTransactionDate,
    String? remarks,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Supplier(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      name: name ?? this.name,
      contactPerson: contactPerson ?? this.contactPerson,
      mobile: mobile ?? this.mobile,
      address: address ?? this.address,
      gstin: gstin ?? this.gstin,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      totalPurchasesPaise: totalPurchasesPaise ?? this.totalPurchasesPaise,
      totalPaymentsMadePaise:
          totalPaymentsMadePaise ?? this.totalPaymentsMadePaise,
      currentOutstandingPaise:
          currentOutstandingPaise ?? this.currentOutstandingPaise,
      lastTransactionDate: lastTransactionDate ?? this.lastTransactionDate,
      remarks: remarks ?? this.remarks,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// TEMPORARY: JSON keys pending confirmation from Intern 3.
  factory Supplier.fromJson(Map<String, dynamic> json) {
    return Supplier(
      id: (json['id'] ?? '').toString(),
      shopId: (json['shop_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      contactPerson: json['contact_person'] as String?,
      mobile: (json['mobile'] ?? '').toString(),
      address: json['address'] as String?,
      gstin: json['gstin'] as String?,
      openingBalancePaise:
          (json['opening_balance_paise'] as num?)?.toInt() ?? 0,
      totalPurchasesPaise:
          (json['total_purchases_paise'] as num?)?.toInt() ?? 0,
      totalPaymentsMadePaise:
          (json['total_payments_made_paise'] as num?)?.toInt() ?? 0,
      currentOutstandingPaise:
          (json['current_outstanding_paise'] as num?)?.toInt() ?? 0,
      lastTransactionDate: json['last_transaction_date'] != null
          ? DateTime.tryParse(json['last_transaction_date'].toString())
          : null,
      remarks: json['remarks'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'].toString())
          : null,
    );
  }

  /// TEMPORARY: Request payload keys pending confirmation from Intern 3.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shop_id': shopId,
      'name': name,
      'contact_person': contactPerson,
      'mobile': mobile,
      'address': address,
      'gstin': gstin,
      'opening_balance_paise': openingBalancePaise,
      'remarks': remarks,
      'is_active': isActive,
    };
  }
}
