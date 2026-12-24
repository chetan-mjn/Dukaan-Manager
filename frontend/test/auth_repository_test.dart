import 'package:dio/dio.dart';
import 'package:dukaan_manager/core/auth/auth_repository.dart';
import 'package:dukaan_manager/core/auth/auth_token_storage.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/test_http_client_adapter.dart';

void main() {
  test(
    'auth uses the backend contracts and retrieves the current shop',
    () async {
      final requests = <RequestOptions>[];
      final storage = _MemoryTokenStorage();
      final client = Dio(BaseOptions(baseUrl: 'http://backend.test'));
      client.httpClientAdapter = TestHttpClientAdapter((options) {
        requests.add(options);
        switch ('${options.method} ${options.path}') {
          case 'GET /':
            return {'message': 'Dukaan Manager API is running!'};
          case 'POST /api/v1/auth/register':
            return {
              'id': 8,
              'name': 'Shop Owner',
              'email': 'owner@example.test',
              'shop_id': 3,
              'role': 'owner',
            };
          case 'POST /api/v1/auth/login':
            return {
              'access_token': 'test-token',
              'token_type': 'bearer',
              'expires_in': 1800,
            };
          case 'GET /api/v1/auth/me':
            return {
              'id': 8,
              'name': 'Shop Owner',
              'email': 'owner@example.test',
              'shop_id': 3,
              'role': 'owner',
            };
          case 'GET /api/v1/shops/me':
            return {
              'id': 3,
              'name': 'Corner Shop',
              'created_at': '2026-01-01T10:00:00Z',
            };
          default:
            throw StateError('Unexpected API request: ${options.path}');
        }
      });
      final repository = AuthRepository(client: client, tokenStorage: storage);

      await repository.checkBackendConnection();
      final registered = await repository.register(
        name: 'Shop Owner',
        email: 'owner@example.test',
        password: 'a-secure-password',
        shopName: 'Corner Shop',
      );
      expect(registered.shopId, 3);

      await repository.login(
        email: 'owner@example.test',
        password: 'a-secure-password',
      );
      expect(storage.token, 'test-token');

      final session = await repository.currentSession();
      expect(session.user.email, 'owner@example.test');
      expect(session.shop.name, 'Corner Shop');
      expect(requests.map((request) => '${request.method} ${request.path}'), [
        'GET /',
        'POST /api/v1/auth/register',
        'POST /api/v1/auth/login',
        'GET /api/v1/auth/me',
        'GET /api/v1/shops/me',
      ]);
    },
  );
}

class _MemoryTokenStorage implements AuthTokenStorage {
  String? token;

  @override
  Future<String?> readToken() async => token;

  @override
  Future<void> writeToken(String token) async {
    this.token = token;
  }

  @override
  Future<void> clearToken() async {
    token = null;
  }
}
