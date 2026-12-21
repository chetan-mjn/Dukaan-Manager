/// Customer category supported by Dukaan Manager.
/// TEMPORARY: Confirm enum wire values ('retail' / 'wholesale') with Intern 3.
enum CustomerType {
  retail('retail', 'Retail'),
  wholesale('wholesale', 'Wholesale');

  const CustomerType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static CustomerType fromApi(String? value) {
    return CustomerType.values.firstWhere(
      (type) => type.apiValue == value?.toLowerCase(),
      orElse: () => CustomerType.retail,
    );
  }
}

/// Customer domain model.
/// TEMPORARY: All JSON field names and integer-paise money fields must be
/// confirmed with Intern 3's FastAPI Pydantic schemas.
class Customer {
  const Customer({
    required this.id,
    required this.shopId,
    required this.name,
    required this.mobile,
    this.address,
    this.customerType = CustomerType.retail,
    this.gstin,
    this.creditLimitPaise = 0,
    this.openingBalancePaise = 0,
    this.totalCreditGivenPaise = 0,
    this.totalPaymentsReceivedPaise = 0,
    this.currentOutstandingPaise = 0,
    this.overdueAmountPaise = 0,
    this.lastTransactionDate,
    this.remarks,
    this.isActive = true,
    this.createdAt,
    this.updatedAt,
  });

  final String id; // TEMPORARY
  final String shopId; // TEMPORARY
  final String name; // TEMPORARY
  final String mobile; // TEMPORARY
  final String? address; // TEMPORARY
  final CustomerType customerType; // TEMPORARY
  final String? gstin; // TEMPORARY
  final int creditLimitPaise; // TEMPORARY (integer paise)
  final int openingBalancePaise; // TEMPORARY (integer paise)
  final int totalCreditGivenPaise; // TEMPORARY (integer paise)
  final int totalPaymentsReceivedPaise; // TEMPORARY (integer paise)
  final int currentOutstandingPaise; // TEMPORARY (integer paise)
  final int overdueAmountPaise; // TEMPORARY (integer paise)
  final DateTime? lastTransactionDate; // TEMPORARY
  final String? remarks; // TEMPORARY
  final bool isActive; // TEMPORARY
  final DateTime? createdAt; // TEMPORARY
  final DateTime? updatedAt; // TEMPORARY

  Customer copyWith({
    String? id,
    String? shopId,
    String? name,
    String? mobile,
    String? address,
    CustomerType? customerType,
    String? gstin,
    int? creditLimitPaise,
    int? openingBalancePaise,
    int? totalCreditGivenPaise,
    int? totalPaymentsReceivedPaise,
    int? currentOutstandingPaise,
    int? overdueAmountPaise,
    DateTime? lastTransactionDate,
    String? remarks,
    bool? isActive,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Customer(
      id: id ?? this.id,
      shopId: shopId ?? this.shopId,
      name: name ?? this.name,
      mobile: mobile ?? this.mobile,
      address: address ?? this.address,
      customerType: customerType ?? this.customerType,
      gstin: gstin ?? this.gstin,
      creditLimitPaise: creditLimitPaise ?? this.creditLimitPaise,
      openingBalancePaise: openingBalancePaise ?? this.openingBalancePaise,
      totalCreditGivenPaise:
          totalCreditGivenPaise ?? this.totalCreditGivenPaise,
      totalPaymentsReceivedPaise:
          totalPaymentsReceivedPaise ?? this.totalPaymentsReceivedPaise,
      currentOutstandingPaise:
          currentOutstandingPaise ?? this.currentOutstandingPaise,
      overdueAmountPaise: overdueAmountPaise ?? this.overdueAmountPaise,
      lastTransactionDate: lastTransactionDate ?? this.lastTransactionDate,
      remarks: remarks ?? this.remarks,
      isActive: isActive ?? this.isActive,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  /// TEMPORARY: JSON keys pending confirmation from Intern 3.
  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: (json['id'] ?? '').toString(),
      shopId: (json['shop_id'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
      mobile: (json['mobile'] ?? '').toString(),
      address: json['address'] as String?,
      customerType: CustomerType.fromApi(json['customer_type'] as String?),
      gstin: json['gstin'] as String?,
      creditLimitPaise: (json['credit_limit_paise'] as num?)?.toInt() ?? 0,
      openingBalancePaise:
          (json['opening_balance_paise'] as num?)?.toInt() ?? 0,
      totalCreditGivenPaise:
          (json['total_credit_given_paise'] as num?)?.toInt() ?? 0,
      totalPaymentsReceivedPaise:
          (json['total_payments_received_paise'] as num?)?.toInt() ?? 0,
      currentOutstandingPaise:
          (json['current_outstanding_paise'] as num?)?.toInt() ?? 0,
      overdueAmountPaise: (json['overdue_amount_paise'] as num?)?.toInt() ?? 0,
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
      'mobile': mobile,
      'address': address,
      'customer_type': customerType.apiValue,
      'gstin': gstin,
      'credit_limit_paise': creditLimitPaise,
      'opening_balance_paise': openingBalancePaise,
      'remarks': remarks,
      'is_active': isActive,
    };
  }
}
