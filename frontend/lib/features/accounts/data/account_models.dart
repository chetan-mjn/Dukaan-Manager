class CustomerAccount {
  const CustomerAccount({
    required this.id,
    required this.name,
    required this.mobileNumber,
    required this.address,
    required this.customerType,
    required this.gstin,
    required this.creditLimit,
    required this.openingBalance,
    required this.remarks,
    required this.isActive,
    required this.outstandingBalance,
    required this.overdueBalance,
    required this.creditLimitUtilization,
    required this.isOverCreditLimit,
  });

  final int id;
  final String name;
  final String? mobileNumber;
  final String? address;
  final String customerType;
  final String? gstin;
  final String? creditLimit;
  final String openingBalance;
  final String? remarks;
  final bool isActive;
  final String outstandingBalance;
  final String overdueBalance;
  final String? creditLimitUtilization;
  final bool isOverCreditLimit;

  factory CustomerAccount.fromJson(Map<String, dynamic> json) {
    return CustomerAccount(
      id: json['id'] as int,
      name: json['name'] as String,
      mobileNumber: json['mobile_number'] as String?,
      address: json['address'] as String?,
      customerType: json['customer_type'] as String? ?? 'retail',
      gstin: json['gstin'] as String?,
      creditLimit: _decimal(json['credit_limit']),
      openingBalance: _decimal(json['opening_balance']) ?? '0',
      remarks: json['remarks'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      outstandingBalance:
          _decimal(json['outstanding_balance']) ?? '0',
      overdueBalance: _decimal(json['overdue_balance']) ?? '0',
      creditLimitUtilization:
          _decimal(json['credit_limit_utilization']),
      isOverCreditLimit:
          json['is_over_credit_limit'] as bool? ?? false,
    );
  }
}

class SupplierAccount {
  const SupplierAccount({
    required this.id,
    required this.name,
    required this.contactPerson,
    required this.mobileNumber,
    required this.address,
    required this.gstin,
    required this.openingBalance,
    required this.remarks,
    required this.isActive,
    required this.outstandingBalance,
  });

  final int id;
  final String name;
  final String? contactPerson;
  final String? mobileNumber;
  final String? address;
  final String? gstin;
  final String openingBalance;
  final String? remarks;
  final bool isActive;
  final String outstandingBalance;

  factory SupplierAccount.fromJson(Map<String, dynamic> json) {
    return SupplierAccount(
      id: json['id'] as int,
      name: json['name'] as String,
      contactPerson: json['contact_person'] as String?,
      mobileNumber: json['mobile_number'] as String?,
      address: json['address'] as String?,
      gstin: json['gstin'] as String?,
      openingBalance: _decimal(json['opening_balance']) ?? '0',
      remarks: json['remarks'] as String?,
      isActive: json['is_active'] as bool? ?? true,
      outstandingBalance:
          _decimal(json['outstanding_balance']) ?? '0',
    );
  }
}

class LedgerEntry {
  const LedgerEntry({
    required this.entryType,
    required this.entryId,
    required this.date,
    required this.description,
    required this.debit,
    required this.credit,
    required this.reference,
    required this.cancelled,
  });

  final String entryType;
  final int entryId;
  final String? date;
  final String description;
  final String debit;
  final String credit;
  final String? reference;
  final bool cancelled;

  factory LedgerEntry.fromJson(Map<String, dynamic> json) {
    return LedgerEntry(
      entryType: json['entry_type'] as String? ?? 'entry',
      entryId: json['entry_id'] as int? ?? 0,
      date: json['date']?.toString(),
      description: json['description'] as String? ?? '',
      debit: _decimal(json['debit']) ?? '0',
      credit: _decimal(json['credit']) ?? '0',
      reference: json['reference']?.toString(),
      cancelled: json['cancelled'] as bool? ?? false,
    );
  }
}

String? _decimal(Object? value) {
  if (value == null) return null;
  return value.toString();
}
