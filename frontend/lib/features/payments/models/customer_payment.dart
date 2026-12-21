import 'payment_mode.dart';

/// Customer payment transaction model.
/// TEMPORARY: All JSON field names and integer-paise amount field must be
/// confirmed with Intern 3's FastAPI Pydantic schemas.
class CustomerPayment {
  const CustomerPayment({
    required this.id,
    required this.shopId,
    required this.customerId,
    this.customerName,
    required this.amountPaise,
    required this.paymentDate,
    required this.paymentMode,
    this.transactionReference,
    this.remarks,
    this.createdAt,
  });

  final String id; // TEMPORARY
  final String shopId; // TEMPORARY
  final String customerId; // TEMPORARY
  final String? customerName; // TEMPORARY
  final int amountPaise; // TEMPORARY (integer paise)
  final DateTime paymentDate; // TEMPORARY
  final PaymentMode paymentMode; // TEMPORARY
  final String? transactionReference; // TEMPORARY
  final String? remarks; // TEMPORARY
  final DateTime? createdAt; // TEMPORARY

  /// TEMPORARY: JSON keys pending confirmation from Intern 3.
  factory CustomerPayment.fromJson(Map<String, dynamic> json) {
    return CustomerPayment(
      id: (json['id'] ?? '').toString(),
      shopId: (json['shop_id'] ?? '').toString(),
      customerId: (json['customer_id'] ?? '').toString(),
      customerName: json['customer_name'] as String?,
      amountPaise: (json['amount_paise'] as num?)?.toInt() ?? 0,
      paymentDate: DateTime.tryParse(
            (json['payment_date'] ?? '').toString(),
          ) ??
          DateTime.now(),
      paymentMode: PaymentMode.fromApi(json['payment_mode'] as String?),
      transactionReference: json['transaction_reference'] as String?,
      remarks: json['remarks'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  /// TEMPORARY: Request payload keys pending confirmation from Intern 3.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shop_id': shopId,
      'customer_id': customerId,
      'amount_paise': amountPaise,
      'payment_date': paymentDate.toIso8601String(),
      'payment_mode': paymentMode.apiValue,
      'transaction_reference': transactionReference,
      'remarks': remarks,
    };
  }
}
