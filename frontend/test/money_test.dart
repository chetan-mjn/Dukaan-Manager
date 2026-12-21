import 'package:dukaan_manager/features/shared/utils/money.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Money.tryParseRupeesToPaise', () {
    test('parses whole rupees, decimals, commas and rupee symbol', () {
      expect(Money.tryParseRupeesToPaise('0'), 0);
      expect(Money.tryParseRupeesToPaise('25'), 2500);
      expect(Money.tryParseRupeesToPaise('25.5'), 2550);
      expect(Money.tryParseRupeesToPaise('25.50'), 2550);
      expect(Money.tryParseRupeesToPaise('1,250.75'), 125075);
      expect(Money.tryParseRupeesToPaise('₹300'), 30000);
    });

    test('rejects invalid or negative values by default', () {
      expect(Money.tryParseRupeesToPaise(''), isNull);
      expect(Money.tryParseRupeesToPaise('abc'), isNull);
      expect(Money.tryParseRupeesToPaise('12.345'), isNull);
      expect(Money.tryParseRupeesToPaise('-10'), isNull);
      expect(Money.tryParseRupeesToPaise('-10.50', allowNegative: true), -1050);
    });
  });

  group('Money.formatPaise', () {
    test('formats INR with Indian digit grouping', () {
      expect(Money.formatPaise(0), '₹0.00');
      expect(Money.formatPaise(9500), '₹95.00');
      expect(Money.formatPaise(100000), '₹1,000.00');
      expect(Money.formatPaise(10000000), '₹1,00,000.00');
      expect(Money.formatPaise(-20000), '-₹200.00');
      expect(Money.formatPaise(500000, trimZeroPaise: true), '₹5,000');
    });
  });

  group('Money.paiseToInputString', () {
    test('converts paise to plain input string', () {
      expect(Money.paiseToInputString(0), '0');
      expect(Money.paiseToInputString(50000), '500');
      expect(Money.paiseToInputString(19550), '195.50');
    });
  });
}
