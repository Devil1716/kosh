import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kosh/features/auth/domain/auth_models.dart';
import 'package:kosh/features/auth/state/auth_controller.dart';
import 'package:kosh/features/social/state/social_store.dart';
import 'package:kosh/features/sync/domain/sync_models.dart';
import 'package:kosh/state/wallet_store.dart';

import 'support/fake_auth_gateway.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(WalletStore, SocialStore, AuthController, FakeAuthGateway)> boot({
    AuthUserView? seed,
  }) async {
    SharedPreferences.setMockInitialValues({});
    final wallet = WalletStore();
    final social = SocialStore();
    final gateway = FakeAuthGateway(seed: seed);
    final auth = AuthController(
      wallet: wallet,
      social: social,
      gateway: gateway,
    );
    await wallet.hydrate();
    await social.hydrate();
    await auth.bootstrap(autoGuestIfOffline: false);
    return (wallet, social, auth, gateway);
  }

  test('bootstrap without firebase shows login gate', () async {
    final bootstrapped = await boot();
    expect(bootstrapped.$3.phase, AuthPhase.signedOut);
    expect(bootstrapped.$3.isSignedOut, isTrue);
    await bootstrapped.$3.continueAsGuest();
    expect(bootstrapped.$3.phase, AuthPhase.guest);
    expect(bootstrapped.$1.scopeId, 'guest');
  });

  test('email login isolates scopes between accounts', () async {
    final bootstrapped = await boot();
    final wallet = bootstrapped.$1;
    final auth = bootstrapped.$3;

    await auth.continueAsGuest();
    final guestCount = wallet.entries.length;
    expect(guestCount, greaterThan(0));

    final err = await auth.registerEmail(
      displayName: 'Alice',
      email: 'alice@kosh.demo',
      password: 'secret1',
    );
    expect(err, isNull);
    expect(auth.phase, AuthPhase.authenticated);
    expect(auth.pendingMigrationOffer, isTrue);

    await auth.migrateGuestData();
    expect(wallet.scopeId, isNot(equals('guest')));
    expect(wallet.entries.length, guestCount);

    await auth.signOut();
    expect(auth.phase, AuthPhase.signedOut);

    final errB = await auth.registerEmail(
      displayName: 'Bob',
      email: 'bob@kosh.demo',
      password: 'secret1',
    );
    expect(errB, isNull);
    expect(auth.isAuthenticated, isTrue);
    expect(wallet.scopeId, isNot('guest'));
    expect(auth.email, 'bob@kosh.demo');
  });

  test('login error surfaces friendly message', () async {
    final bootstrapped = await boot();
    final auth = bootstrapped.$3;
    final gateway = bootstrapped.$4;
    gateway.failNext = true;
    gateway.failCode = 'wrong-password';
    final err = await auth.signInEmail('x@y.com', 'bad');
    expect(err, contains("couldn't sign you in"));
  });

  test('password reset records request without leaking existence', () async {
    final bootstrapped = await boot();
    final auth = bootstrapped.$3;
    final gateway = bootstrapped.$4;
    final err = await auth.sendPasswordReset('missing@kosh.demo');
    expect(err, isNull);
    expect(gateway.resetCalled, isTrue);
    expect(gateway.lastResetEmail, 'missing@kosh.demo');
  });

  test('registration validation rejects weak password via gateway', () async {
    final bootstrapped = await boot();
    final auth = bootstrapped.$3;
    final err = await auth.registerEmail(
      displayName: 'Sam',
      email: 'sam@kosh.demo',
      password: '123',
    );
    expect(err, contains('stronger password'));
  });

  test('conflict resolver prefers newer updatedAt', () {
    const resolver = ConflictResolver();
    final winner = resolver.prefer(
      local: {
        'id': '1',
        'updatedAt': '2026-01-01T00:00:00.000',
        'note': 'local',
      },
      remote: {
        'id': '1',
        'updatedAt': '2026-02-01T00:00:00.000',
        'note': 'remote',
      },
    );
    expect(winner?['note'], 'remote');
  });

  test('auth messages map network failures', () {
    expect(
      AuthMessages.fromCode('network-request-failed'),
      contains('offline'),
    );
  });
}
