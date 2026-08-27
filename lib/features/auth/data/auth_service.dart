import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../../../core/network/firebase_gateway.dart';
import '../domain/auth_gateway.dart';
import '../domain/auth_models.dart';

class FirebaseAuthGateway implements AuthGateway {
  FirebaseAuthGateway({FirebaseAuth? auth}) : _authOverride = auth;

  final FirebaseAuth? _authOverride;
  bool _googleReady = false;

  FirebaseAuth get _auth => _authOverride ?? FirebaseAuth.instance;

  @override
  AuthUserView? get currentUser {
    if (!FirebaseGateway.isReady) return null;
    return _map(_auth.currentUser);
  }

  @override
  Stream<AuthUserView?> authStateChanges() {
    if (!FirebaseGateway.isReady) {
      return Stream<AuthUserView?>.value(null);
    }
    return _auth.authStateChanges().map(_map);
  }

  @override
  Future<AuthUserView> signInEmail(String email, String password) async {
    _requireFirebase();
    try {
      final cred = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      return _requireUser(cred.user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code, e.message);
    }
  }

  @override
  Future<AuthUserView> registerEmail({
    required String email,
    required String password,
    required String displayName,
  }) async {
    _requireFirebase();
    try {
      final cred = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      await cred.user?.updateDisplayName(displayName.trim());
      await cred.user?.reload();
      return _requireUser(_auth.currentUser, name: displayName.trim());
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code, e.message);
    }
  }

  @override
  Future<AuthUserView> signInWithGoogle() async {
    _requireFirebase();
    try {
      if (kIsWeb) {
        final provider = GoogleAuthProvider()
          ..addScope('email')
          ..addScope('profile');
        final cred = await _auth.signInWithPopup(provider);
        return _requireUser(cred.user);
      }

      await _ensureGoogle();
      final account = await GoogleSignIn.instance.authenticate();
      final idToken = account.authentication.idToken;
      if (idToken == null || idToken.isEmpty) {
        throw AuthException('google-unavailable', 'Missing Google ID token.');
      }
      final credential = GoogleAuthProvider.credential(idToken: idToken);
      final cred = await _auth.signInWithCredential(credential);
      return _requireUser(cred.user);
    } on AuthException {
      rethrow;
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code, e.message);
    } catch (e) {
      final text = e.toString().toLowerCase();
      if (text.contains('cancel') || text.contains('canceled')) {
        throw AuthException('user-cancelled');
      }
      throw AuthException('google-unavailable', e.toString());
    }
  }

  @override
  Future<AuthUserView> signInAnonymously() async {
    _requireFirebase();
    try {
      final cred = await _auth.signInAnonymously();
      return _requireUser(cred.user);
    } on FirebaseAuthException catch (e) {
      throw AuthException(e.code, e.message);
    }
  }

  @override
  Future<void> sendPasswordReset(String email) async {
    _requireFirebase();
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      // Avoid leaking account existence beyond Firebase's own behavior.
      if (e.code == 'user-not-found' || e.code == 'invalid-email') {
        return;
      }
      throw AuthException(e.code, e.message);
    }
  }

  @override
  Future<void> signOut() async {
    if (!FirebaseGateway.isReady) return;
    try {
      if (!kIsWeb && _googleReady) {
        await GoogleSignIn.instance.signOut();
      }
    } catch (_) {
      // Best-effort Google sign-out.
    }
    await _auth.signOut();
  }

  Future<void> _ensureGoogle() async {
    if (_googleReady) return;
    try {
      await GoogleSignIn.instance.initialize();
      _googleReady = true;
    } catch (e) {
      throw AuthException('google-unavailable', e.toString());
    }
  }

  void _requireFirebase() {
    if (!FirebaseGateway.isReady) {
      throw AuthException(
        'network-request-failed',
        'Firebase is not available on this session.',
      );
    }
  }

  AuthUserView _requireUser(User? user, {String? name}) {
    final mapped = _map(user, name: name);
    if (mapped == null) {
      throw AuthException('invalid-credential', 'No authenticated user.');
    }
    return mapped;
  }

  AuthUserView? _map(User? user, {String? name}) {
    if (user == null) return null;
    return AuthUserView(
      uid: user.uid,
      displayName: name ?? user.displayName ?? 'You',
      email: user.email ?? '',
      photoUrl: user.photoURL ?? '',
      phoneNumber: user.phoneNumber ?? '',
      isAnonymous: user.isAnonymous,
    );
  }
}

/// Legacy adapter used by SocialStore until fully migrated to AuthController.
class AuthService {
  AuthService({AuthGateway? gateway})
    : _gateway = gateway ?? FirebaseAuthGateway();

  final AuthGateway _gateway;

  AuthUserView? get currentUserView => _gateway.currentUser;

  bool get signedIn => _gateway.currentUser != null;

  Future<AuthUserView> signInAnonymously() => _gateway.signInAnonymously();

  Future<AuthUserView> signInEmail(String email, String password) =>
      _gateway.signInEmail(email, password);

  Future<AuthUserView> registerEmail(
    String email,
    String password,
    String name,
  ) => _gateway.registerEmail(
    email: email,
    password: password,
    displayName: name,
  );

  Future<AuthUserView> signInWithGoogle() => _gateway.signInWithGoogle();

  Future<void> sendPasswordReset(String email) =>
      _gateway.sendPasswordReset(email);

  Future<void> signOut() => _gateway.signOut();
}
