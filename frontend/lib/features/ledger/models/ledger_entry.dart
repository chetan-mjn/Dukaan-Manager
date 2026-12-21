import '../../payments/models/payment_mode.dart';

/// Party type for a ledger entry.
/// TEMPORARY: Confirm wire values with Intern 3.
enum LedgerPartyType {
  customer('customer'),
  supplier('supplier');

  const LedgerPartyType(this.apiValue);
  final String apiValue;

  static LedgerPartyType fromApi(String? value) {
    return LedgerPartyType.values.firstWhere(
      (type) => type.apiValue == value?.toLowerCase(),
      orElse: () => LedgerPartyType.customer,
    );
  }
}

/// Type of transaction recorded in customer/supplier ledger.
/// TEMPORARY: Confirm wire values with Intern 3.
enum LedgerEntryType {
  openingBalance('opening_balance', 'Opening Balance'),
  creditSale('credit_sale', 'Credit Sale'),
  purchase('purchase', 'Purchase'),
  customerPayment('customer_payment', 'Payment Received'),
  supplierPayment('supplier_payment', 'Payment Made'),
  adjustment('adjustment', 'Adjustment');

  const LedgerEntryType(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static LedgerEntryType fromApi(String? value) {
    return LedgerEntryType.values.firstWhere(
      (type) => type.apiValue == value?.toLowerCase(),
      orElse: () => LedgerEntryType.adjustment,
    );
  }
}

/// Chronological ledger entry for a customer or supplier.
/// TEMPORARY: All JSON field names and integer-paise money fields must be
/// confirmed with Intern 3's FastAPI Pydantic schemas.
class LedgerEntry {
  const LedgerEntry({
    required this.id,
    required this.shopId,
    required this.partyType,
    required this.partyId,
    required this.entryType,
    this.referenceId,
    this.referenceNumber,
    this.debitPaise = 0,
    this.creditPaise = 0,
    this.runningBalancePaise = 0,
    required this.entryDate,
    this.paymentMode,
    this.description,
    this.createdAt,
  });

  final String id; // TEMPORARY
  final String shopId; // TEMPORARY
  final LedgerPartyType partyType; // TEMPORARY
  final String partyId; // TEMPORARY
  final LedgerEntryType entryType; // TEMPORARY
  final String? referenceId; // TEMPORARY
  final String? referenceNumber; // TEMPORARY
  final int debitPaise; // TEMPORARY (increases balance owed)
  final int creditPaise; // TEMPORARY (reduces balance owed)
  final int runningBalancePaise; // TEMPORARY
  final DateTime entryDate; // TEMPORARY
  final PaymentMode? paymentMode; // TEMPORARY
  final String? description; // TEMPORARY
  final DateTime? createdAt; // TEMPORARY

  /// TEMPORARY: JSON keys pending confirmation from Intern 3.
  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      id: (json['id'] ?? '').toString(),
      shopId: (json['shop_id'] ?? '').toString(),
      partyType: LedgerPartyType.fromApi(json['party_type'] as String?),
      partyId: (json['party_id'] ?? '').toString(),
      entryType: LedgerEntryType.fromApi(json['entry_type'] as String?),
      referenceId: json['reference_id'] as String?,
      referenceNumber: json['reference_number'] as String?,
      debitPaise: (json['debit_paise'] as num?)?.toInt() ?? 0,
      creditPaise: (json['credit_paise'] as num?)?.toInt() ?? 0,
      runningBalancePaise:
          (json['running_balance_paise'] as num?)?.toInt() ?? 0,
      entryDate: DateTime.tryParse(
            (json['entry_date'] ?? '').toString(),
          ) ??
          DateTime.now(),
      paymentMode: json['payment_mode'] != null
          ? PaymentMode.fromApi(json['payment_mode'] as String?)
          : null,
      description: json['description'] as String?,
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'].toString())
          : null,
    );
  }

  /// TEMPORARY: Pending confirmation from Intern 3.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'shop_id': shopId,
      'party_type': partyType.apiValue,
      'party_id': partyId,
      'entry_type': entryType.apiValue,
      'reference_id': referenceId,
      'reference_number': referenceNumber,
      'debit_paise': debitPaise,
      'credit_paise': creditPaise,
      'running_balance_paise': runningBalancePaise,
      'entry_date': entryDate.toIso8601String(),
      'payment_mode': paymentMode?.apiValue,
      'description': description,
    };
  }
}
