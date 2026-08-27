import '../domain/auth_models.dart';

/// Abstraction over Firebase Auth so unit tests never need a real project.
abstract class AuthGateway {
  AuthUserView? get currentUser;

  Stream<AuthUserView?> authStateChanges();

  Future<AuthUserView> signInEmail(String email, String password);

  Future<AuthUserView> registerEmail({
    required String email,
    required String password,
    required String displayName,
  });

  Future<AuthUserView> signInWithGoogle();

  Future<AuthUserView> signInAnonymously();

  Future<void> sendPasswordReset(String email);

  Future<void> signOut();
}

class AuthException implements Exception {
  AuthException(this.code, [this.message]);

  final String code;
  final String? message;

  @override
  String toString() => 'AuthException($code)';
}
