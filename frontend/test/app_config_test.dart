import 'package:dukaan_manager/core/config/app_config.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('AppConfig', () {
    test('accepts HTTP and HTTPS backend URLs', () {
      expect(
        const AppConfig(apiBaseUrl: 'http://10.0.2.2:8000').isValid,
        isTrue,
      );
      expect(
        const AppConfig(apiBaseUrl: 'https://api.example.com').isValid,
        isTrue,
      );
    });

    test('rejects empty, unsupported and credential-bearing URLs', () {
      expect(const AppConfig(apiBaseUrl: '').isValid, isFalse);
      expect(
        const AppConfig(apiBaseUrl: 'ftp://api.example.com').isValid,
        isFalse,
      );
      expect(
        const AppConfig(apiBaseUrl: 'https://user:pass@example.com').isValid,
        isFalse,
      );
    });
  });
}
