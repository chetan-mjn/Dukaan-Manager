import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_exception.dart';
import 'auth_repository.dart';
import 'auth_state.dart';

final authControllerProvider = NotifierProvider<AuthController, AuthState>(
  AuthController.new,
);

class AuthController extends Notifier<AuthState> {
  @override
  AuthState build() => const AuthState.checking();

  Future<void> restoreSession() async {
    state = const AuthState.checking();
    try {
      final session = await ref.read(authRepositoryProvider).restoreSession();
      state = session == null
          ? const AuthState.signedOut()
          : AuthState.signedIn(session);
    } on ApiException catch (error) {
      state = AuthState.failed(error.message);
    } on FormatException {
      state = const AuthState.failed(
        'The server returned an unexpected response. Please try again.',
      );
    } on Object {
      state = const AuthState.failed(
        'Could not restore your session. Check your connection and try again.',
      );
    }
  }

  Future<bool> login({required String email, required String password}) async {
    state = const AuthState.signedOut(isSubmitting: true);
    try {
      final repository = ref.read(authRepositoryProvider);
      await repository.login(email: email, password: password);
      state = AuthState.signedIn(await repository.currentSession());
      return true;
    } on ApiException catch (error) {
      state = AuthState.signedOut(errorMessage: error.message);
    } on FormatException {
      state = const AuthState.signedOut(
        errorMessage: 'The server returned an unexpected response.',
      );
    } on Object {
      state = const AuthState.signedOut(
        errorMessage: 'Could not sign in. Check your connection and try again.',
      );
    }
    return false;
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String shopName,
  }) async {
    state = const AuthState.signedOut(isSubmitting: true);
    try {
      await ref
          .read(authRepositoryProvider)
          .register(
            name: name,
            email: email,
            password: password,
            shopName: shopName,
          );
      state = const AuthState.signedOut(
        successMessage: 'Your shop account is ready. Sign in to continue.',
      );
      return true;
    } on ApiException catch (error) {
      state = AuthState.signedOut(errorMessage: error.message);
    } on FormatException {
      state = const AuthState.signedOut(
        errorMessage: 'The server returned an unexpected response.',
      );
    } on Object {
      state = const AuthState.signedOut(
        errorMessage: 'Could not create your account. Try again.',
      );
    }
    return false;
  }

  Future<void> logout() async {
    try {
      await ref.read(authRepositoryProvider).logout();
      state = const AuthState.signedOut();
    } on Object {
      state = const AuthState.signedOut(
        errorMessage: 'Could not clear the saved session. Please try again.',
      );
    }
  }
}
