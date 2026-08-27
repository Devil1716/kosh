import 'dart:async';

import 'package:kosh/features/auth/domain/auth_gateway.dart';
import 'package:kosh/features/auth/domain/auth_models.dart';

class FakeAuthGateway implements AuthGateway {
  FakeAuthGateway({AuthUserView? seed}) : _user = seed;

  AuthUserView? _user;
  final _controller = StreamController<AuthUserView?>.broadcast();
  bool failNext = false;
  String failCode = 'invalid-credential';
  bool resetCalled = false;
  String? lastResetEmail;

  @override
  AuthUserView? get currentUser => _user;

  @override
  Stream<AuthUserView?> authStateChanges() => _controller.stream;

  void emit(AuthUserView? user) {
    _user = user;
    _controller.add(user);
  }

  @override
  Future<AuthUserView> signInEmail(String email, String password) async {
    if (failNext) {
      failNext = false;
      throw AuthException(failCode);
    }
    final user = AuthUserView(
      uid: 'uid-${email.hashCode.abs()}',
      displayName: email.split('@').first,
      email: email.trim(),
    );
    emit(user);
    return user;
  }

  @override
  Future<AuthUserView> registerEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    if (password.length < 6) throw AuthException('weak-password');
    final user = AuthUserView(
      uid: 'uid-${email.hashCode.abs()}',
      displayName: displayName,
      email: email.trim(),
    );
    emit(user);
    return user;
  }

  @override
  Future<AuthUserView> signInWithGoogle() async {
    if (failNext) {
      failNext = false;
      throw AuthException(failCode);
    }
    const user = AuthUserView(
      uid: 'google-uid',
      displayName: 'Google User',
      email: 'google@kosh.demo',
      photoUrl: 'https://example.com/a.png',
    );
    emit(user);
    return user;
  }

  @override
  Future<AuthUserView> signInAnonymously() async {
    const user = AuthUserView(
      uid: 'anon-uid',
      displayName: 'Guest',
      email: '',
      isAnonymous: true,
    );
    emit(user);
    return user;
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    resetCalled = true;
    lastResetEmail = email.trim();
    if (failNext) {
      failNext = false;
      throw AuthException(failCode);
    }
  }

  @override
  Future<void> signOut() async {
    emit(null);
  }

  void dispose() {
    _controller.close();
  }
}
