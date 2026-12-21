/// Supported payment modes for customer and supplier payments.
/// TEMPORARY: Confirm exact API enum strings with Intern 3.
enum PaymentMode {
  cash('cash', 'Cash'),
  upi('upi', 'UPI'),
  card('card', 'Card'),
  bankTransfer('bank_transfer', 'Bank Transfer'),
  other('other', 'Other');

  const PaymentMode(this.apiValue, this.label);

  final String apiValue;
  final String label;

  static PaymentMode fromApi(String? value) {
    return PaymentMode.values.firstWhere(
      (mode) => mode.apiValue == value?.toLowerCase(),
      orElse: () => PaymentMode.cash,
    );
  }
}
