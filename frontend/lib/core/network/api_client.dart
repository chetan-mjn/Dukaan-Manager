import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../auth/auth_token_storage.dart';
import '../auth/secure_auth_token_storage.dart';
import '../config/app_config.dart';

final authTokenStorageProvider = Provider<AuthTokenStorage>(
  (ref) => SecureAuthTokenStorage(),
);

final apiClientProvider = Provider<Dio>((ref) {
  final config = ref.watch(appConfigProvider);
  final baseUri = config.apiBaseUri;
  if (baseUri == null) {
    throw StateError('A valid API_BASE_URL is required.');
  }

  final tokenStorage = ref.watch(authTokenStorageProvider);
  final client = Dio(
    BaseOptions(
      baseUrl: baseUri.toString(),
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 20),
      sendTimeout: const Duration(seconds: 20),
      headers: const {'Accept': 'application/json'},
    ),
  );
  client.interceptors.add(
    InterceptorsWrapper(
      onRequest: (options, handler) async {
        final token = await tokenStorage.readToken();
        if (token != null && token.isNotEmpty) {
          options.headers['Authorization'] = 'Bearer $token';
        }
        handler.next(options);
      },
      onError: (error, handler) async {
        if (error.response?.statusCode == 401) {
          await tokenStorage.clearToken();
        }
        handler.next(error);
      },
    ),
  );
  ref.onDispose(client.close);
  return client;
});
