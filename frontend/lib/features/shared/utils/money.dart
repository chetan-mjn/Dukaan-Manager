/// Decimal-safe INR money helper using integer paise (no floating point).
class Money {
  Money._();

  static final RegExp _validAmountPattern = RegExp(r'^-?\d+(?:\.\d{1,2})?$');

  /// Parses a rupee string (e.g. "250", "250.5", "1,250.75", "₹500") into
  /// integer paise. Returns `null` if invalid or negative (unless
  /// [allowNegative] is true).
  static int? tryParseRupeesToPaise(
    String input, {
    bool allowNegative = false,
  }) {
    final cleaned = input.trim().replaceAll('₹', '').replaceAll(',', '').trim();
    if (cleaned.isEmpty || !_validAmountPattern.hasMatch(cleaned)) {
      return null;
    }

    final isNegative = cleaned.startsWith('-');
    if (isNegative && !allowNegative) {
      return null;
    }

    final unsigned = isNegative ? cleaned.substring(1) : cleaned;
    final parts = unsigned.split('.');
    final rupees = int.tryParse(parts[0]);
    if (rupees == null) {
      return null;
    }

    var paise = 0;
    if (parts.length == 2) {
      final frac = parts[1].padRight(2, '0');
      paise = int.tryParse(frac) ?? 0;
    }

    final total = rupees * 100 + paise;
    return isNegative ? -total : total;
  }

  /// Formats integer [paise] into Indian rupee notation (e.g. `₹1,00,000.00`).
  static String formatPaise(
    int paise, {
    bool includeSymbol = true,
    bool trimZeroPaise = false,
  }) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remainderPaise = absPaise % 100;

    final groupedRupees = _formatIndianGrouping(rupees.toString());
    final showDecimals = !(trimZeroPaise && remainderPaise == 0);
    final decimalPart = showDecimals
        ? '.${remainderPaise.toString().padLeft(2, '0')}'
        : '';

    final symbol = includeSymbol ? '₹' : '';
    final sign = isNegative ? '-' : '';
    return '$sign$symbol$groupedRupees$decimalPart';
  }

  /// Converts [paise] to a plain numeric string for prefilling form inputs.
  static String paiseToInputString(int paise) {
    final isNegative = paise < 0;
    final absPaise = paise.abs();
    final rupees = absPaise ~/ 100;
    final remainderPaise = absPaise % 100;
    final sign = isNegative ? '-' : '';
    if (remainderPaise == 0) {
      return '$sign$rupees';
    }
    return '$sign$rupees.${remainderPaise.toString().padLeft(2, '0')}';
  }

  static String _formatIndianGrouping(String digits) {
    if (digits.length <= 3) {
      return digits;
    }
    final lastThree = digits.substring(digits.length - 3);
    var remaining = digits.substring(0, digits.length - 3);
    final groups = <String>[];
    while (remaining.length > 2) {
      groups.insert(0, remaining.substring(remaining.length - 2));
      remaining = remaining.substring(0, remaining.length - 2);
    }
    if (remaining.isNotEmpty) {
      groups.insert(0, remaining);
    }
    return '${groups.join(',')},$lastThree';
  }
}
