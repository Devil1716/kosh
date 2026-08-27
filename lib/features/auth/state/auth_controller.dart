import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/network/firebase_gateway.dart';
import '../../../core/storage/local_scope.dart';
import '../../../state/wallet_store.dart';
import '../../social/state/social_store.dart';
import '../../sync/data/kosh_sync_service.dart';
import '../data/auth_service.dart';
import '../domain/auth_gateway.dart';
import '../domain/auth_models.dart';

class AuthController extends ChangeNotifier {
  AuthController({
    required WalletStore wallet,
    required SocialStore social,
    AuthGateway? gateway,
    KoshSyncService? syncService,
  }) : _wallet = wallet,
       _social = social,
       _gateway = gateway ?? FirebaseAuthGateway(),
       sync =
           syncService ??
           KoshSyncService(
             wallet: wallet,
             social: social,
             remote: social.remoteForSync,
           );

  final WalletStore _wallet;
  final SocialStore _social;
  final AuthGateway _gateway;
  final KoshSyncService sync;

  AuthPhase phase = AuthPhase.unknown;
  AuthUserView? currentUser;
  String? lastError;
  bool busy = false;
  bool pendingMigrationOffer = false;
  StreamSubscription<AuthUserView?>? _sub;

  bool get isGuest => phase == AuthPhase.guest;
  bool get isAuthenticated =>
      phase == AuthPhase.authenticated && currentUser != null;
  bool get isSignedOut => phase == AuthPhase.signedOut;
  String? get uid => currentUser?.uid;
  String get displayName => currentUser?.displayName ?? _social.me.displayName;
  String get email => currentUser?.email ?? '';
  String get photoUrl => currentUser?.photoUrl ?? '';

  Future<void> bootstrap({bool autoGuestIfOffline = false}) async {
    phase = AuthPhase.loading;
    notifyListeners();

    final cloud = FirebaseGateway.isReady;
    final existing = _gateway.currentUser;
    final guestChosen = await LocalScope.guestChosen();

    // Restored Firebase session → straight to the app.
    if (cloud && existing != null && !existing.isAnonymous) {
      await _enterAuthenticated(existing, offerMigration: false);
      _listen();
      return;
    }

    // Returning guest who already tapped "Continue as Guest".
    if (guestChosen) {
      await _enterGuest(persistChoice: false);
      if (cloud) _listen();
      return;
    }

    // Tests / special hosts may skip the gate when Firebase is missing.
    if (!cloud && autoGuestIfOffline) {
      await _enterGuest(persistChoice: false);
      return;
    }

    // First launch (online or offline): show the login experience.
    // "Continue as Guest" works fully offline.
    phase = AuthPhase.signedOut;
    currentUser = null;
    notifyListeners();
    if (cloud) _listen();
  }

  /// Leave guest mode and show the welcome/login screen again.
  Future<void> showLoginGate() async {
    await LocalScope.setGuestChosen(false);
    await LocalScope.saveSessionMode('signedOut');
    currentUser = null;
    pendingMigrationOffer = false;
    sync.bindOffline();
    phase = AuthPhase.signedOut;
    notifyListeners();
  }

  void _listen() {
    _sub?.cancel();
    if (!FirebaseGateway.isReady) return;
    _sub = _gateway.authStateChanges().listen((user) async {
      if (busy) return;
      if (user != null && !user.isAnonymous) {
        if (phase != AuthPhase.authenticated || currentUser?.uid != user.uid) {
          await _enterAuthenticated(user, offerMigration: false);
        }
      }
    });
  }

  Future<void> continueAsGuest() async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      await _enterGuest(persistChoice: true);
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<String?> signInEmail(String email, String password) =>
      _runAuth(() => _gateway.signInEmail(email, password));

  Future<String?> registerEmail({
    required String displayName,
    required String email,
    required String password,
  }) {
    return _runAuth(
      () => _gateway.registerEmail(
        email: email,
        password: password,
        displayName: displayName,
      ),
      fromGuest: isGuest,
    );
  }

  Future<String?> signInWithGoogle() =>
      _runAuth(() => _gateway.signInWithGoogle(), fromGuest: isGuest);

  Future<String?> sendPasswordReset(String email) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      await _gateway.sendPasswordReset(email);
      return null;
    } on AuthException catch (e) {
      lastError = AuthMessages.fromCode(e.code);
      return lastError;
    } catch (_) {
      lastError = 'Could not send a reset email right now.';
      return lastError;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    busy = true;
    notifyListeners();
    try {
      await _gateway.signOut();
      sync.bindOffline();
      currentUser = null;
      pendingMigrationOffer = false;
      await LocalScope.saveSessionMode('signedOut');
      await LocalScope.setGuestChosen(false);
      await _wallet.switchScope(LocalScope.guest, seedIfEmpty: false);
      await _social.switchScope(LocalScope.guest, seedIfEmpty: false);
      phase = AuthPhase.signedOut;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> migrateGuestData() async {
    final user = currentUser;
    if (user == null) return;
    busy = true;
    notifyListeners();
    try {
      await _wallet.migrateGuestDataTo(user.uid);
      await _social.migrateGuestDataTo(user.uid);
      await _wallet.switchScope(user.uid, seedIfEmpty: false);
      await _social.switchScope(user.uid, seedIfEmpty: false);
      await _social.applyAuthenticatedProfile(user);
      pendingMigrationOffer = false;
      sync.bindAuthenticated(user.uid);
      await sync.sync();
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> startFreshAfterAuth() async {
    final user = currentUser;
    if (user == null) return;
    pendingMigrationOffer = false;
    await _wallet.switchScope(user.uid, seedIfEmpty: true);
    await _social.switchScope(user.uid, seedIfEmpty: true);
    await _social.applyAuthenticatedProfile(user);
    sync.bindAuthenticated(user.uid);
    await sync.sync();
    notifyListeners();
  }

  Future<void> syncNow() => sync.sync();

  Future<String?> _runAuth(
    Future<AuthUserView> Function() action, {
    bool fromGuest = false,
  }) async {
    busy = true;
    lastError = null;
    notifyListeners();
    try {
      final user = await action();
      await _enterAuthenticated(user, offerMigration: fromGuest);
      return null;
    } on AuthException catch (e) {
      lastError = AuthMessages.fromCode(e.code);
      if (phase == AuthPhase.unknown || phase == AuthPhase.loading) {
        phase = AuthPhase.signedOut;
      }
      return lastError;
    } catch (_) {
      lastError = "We couldn't sign you in. Please check your credentials.";
      return lastError;
    } finally {
      busy = false;
      notifyListeners();
    }
  }

  Future<void> _enterGuest({required bool persistChoice}) async {
    currentUser = null;
    pendingMigrationOffer = false;
    await _wallet.switchScope(LocalScope.guest, seedIfEmpty: true);
    await _social.switchScope(LocalScope.guest, seedIfEmpty: true);
    if (persistChoice) {
      await LocalScope.setGuestChosen(true);
      await LocalScope.saveSessionMode('guest');
    }
    sync.bindOffline();
    phase = AuthPhase.guest;
    notifyListeners();
  }

  Future<void> _enterAuthenticated(
    AuthUserView user, {
    required bool offerMigration,
  }) async {
    currentUser = user;
    await LocalScope.setGuestChosen(false);
    await LocalScope.saveSessionMode('authenticated', uid: user.uid);

    final hadGuestData =
        offerMigration &&
        _wallet.scopeId == LocalScope.guest &&
        _wallet.entries.isNotEmpty;

    if (hadGuestData) {
      pendingMigrationOffer = true;
      phase = AuthPhase.authenticated;
      notifyListeners();
      return;
    }

    await _wallet.switchScope(user.uid, seedIfEmpty: true);
    await _social.switchScope(user.uid, seedIfEmpty: true);
    await _social.applyAuthenticatedProfile(user);
    pendingMigrationOffer = false;
    sync.bindAuthenticated(user.uid);
    unawaited(sync.sync());
    phase = AuthPhase.authenticated;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    sync.dispose();
    super.dispose();
  }
}

class AuthScope extends InheritedNotifier<AuthController> {
  const AuthScope({
    super.key,
    required AuthController controller,
    required super.child,
  }) : super(notifier: controller);

  static AuthController of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'AuthScope missing');
    return scope!.notifier!;
  }

  static AuthController? maybeOf(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<AuthScope>()?.notifier;
  }
}
