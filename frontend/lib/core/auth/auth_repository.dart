import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/api_exception.dart';
import 'auth_models.dart';
import 'auth_token_storage.dart';

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(
    client: ref.watch(apiClientProvider),
    tokenStorage: ref.watch(authTokenStorageProvider),
  );
});

class AuthRepository {
  const AuthRepository({required this._client, required this._tokenStorage});

  final Dio _client;
  final AuthTokenStorage _tokenStorage;

  Future<AuthSession?> restoreSession() async {
    await checkBackendConnection();
    final token = await _tokenStorage.readToken();
    if (token == null || token.isEmpty) return null;

    try {
      return await _fetchSession();
    } on ApiException catch (error) {
      if (error.statusCode == 401) {
        await _tokenStorage.clearToken();
        return null;
      }
      rethrow;
    }
  }

  Future<void> login({required String email, required String password}) async {
    final response = await _request(
      () => _client.post(
        '/api/v1/auth/login',
        data: {'email': email.trim(), 'password': password},
      ),
    );
    final body = jsonObject(response.data);
    final token = body['access_token'];
    final tokenType = body['token_type'];
    if (token is! String || token.isEmpty || tokenType != 'bearer') {
      throw const FormatException('Invalid login response from server');
    }
    await _tokenStorage.writeToken(token);
  }

  Future<AuthUser> register({
    required String name,
    required String email,
    required String password,
    required String shopName,
  }) async {
    final response = await _request(
      () => _client.post(
        '/api/v1/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
          'shop_name': shopName.trim(),
        },
      ),
    );
    return AuthUser.fromJson(jsonObject(response.data));
  }

  Future<AuthSession> currentSession() => _fetchSession();

  Future<void> logout() => _tokenStorage.clearToken();

  Future<void> checkBackendConnection() async {
    final response = await _request(() => _client.get('/'));
    final body = jsonObject(response.data);
    if (body['message'] != 'Dukaan Manager API is running!') {
      throw const FormatException('Unexpected response from the backend');
    }
  }

  Future<AuthSession> _fetchSession() async {
    final userResponse = await _request(() => _client.get('/api/v1/auth/me'));
    final shopResponse = await _request(() => _client.get('/api/v1/shops/me'));
    return AuthSession(
      user: AuthUser.fromJson(jsonObject(userResponse.data)),
      shop: ShopProfile.fromJson(jsonObject(shopResponse.data)),
    );
  }

  Future<Response<dynamic>> _request(
    Future<Response<dynamic>> Function() request,
  ) async {
    try {
      return await request();
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}
