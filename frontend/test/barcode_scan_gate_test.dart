import 'package:dukaan_manager/core/widgets/barcode_scanner_dialog.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('suppresses immediate repeat scans and accepts intentional rescans', () {
    final gate = BarcodeScanGate(cooldown: const Duration(seconds: 1));
    final start = DateTime(2026, 12, 29, 12);

    expect(gate.shouldAccept(' 890123 ', now: start), isTrue);
    expect(
      gate.shouldAccept(
        '890123',
        now: start.add(const Duration(milliseconds: 500)),
      ),
      isFalse,
    );
    expect(
      gate.shouldAccept('890123', now: start.add(const Duration(seconds: 1))),
      isTrue,
    );
  });

  test('allows different products and rejects empty values', () {
    final gate = BarcodeScanGate();
    final now = DateTime(2026, 12, 29, 12);

    expect(gate.shouldAccept('890123', now: now), isTrue);
    expect(gate.shouldAccept('890456', now: now), isTrue);
    expect(gate.shouldAccept('  ', now: now), isFalse);
  });
}
