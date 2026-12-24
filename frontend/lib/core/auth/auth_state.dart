import 'auth_models.dart';

enum AuthStatus { checking, signedOut, signedIn, failed }

class AuthState {
  const AuthState({
    required this.status,
    this.session,
    this.isSubmitting = false,
    this.errorMessage,
    this.successMessage,
  });

  const AuthState.checking() : this(status: AuthStatus.checking);
  const AuthState.signedOut({
    String? errorMessage,
    String? successMessage,
    bool isSubmitting = false,
  }) : this(
         status: AuthStatus.signedOut,
         errorMessage: errorMessage,
         successMessage: successMessage,
         isSubmitting: isSubmitting,
       );
  const AuthState.signedIn(AuthSession session)
    : this(status: AuthStatus.signedIn, session: session);
  const AuthState.failed(String message)
    : this(status: AuthStatus.failed, errorMessage: message);

  final AuthStatus status;
  final AuthSession? session;
  final bool isSubmitting;
  final String? errorMessage;
  final String? successMessage;
}
