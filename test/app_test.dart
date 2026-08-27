import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kosh/app.dart';
import 'package:kosh/core/storage/local_scope.dart';
import 'package:kosh/state/wallet_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<WalletStore> readyStore() async {
    SharedPreferences.setMockInitialValues({LocalScope.guestChosenKey: true});
    final store = WalletStore();
    await store.hydrate();
    return store;
  }

  testWidgets('first launch shows demo ledger and add button', (tester) async {
    final store = await readyStore();

    await tester.pumpWidget(
      KoshApp(store: store, autoGuestWhenCloudMissing: true),
    );
    await tester.pumpAndSettle();

    expect(find.text('Kosh'), findsWidgets);
    expect(find.text('Office lunch'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
  });

  testWidgets('search filters the month list', (tester) async {
    final store = await readyStore();

    await tester.pumpWidget(
      KoshApp(store: store, autoGuestWhenCloudMissing: true),
    );
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField).first, 'metro');
    await tester.pumpAndSettle();

    expect(find.text('Namma Metro'), findsOneWidget);
    expect(find.text('Office lunch'), findsNothing);
  });

  testWidgets('cold start shows login gate with Continue as Guest', (
    tester,
  ) async {
    SharedPreferences.setMockInitialValues({});
    final store = WalletStore();
    await store.hydrate();

    await tester.pumpWidget(
      KoshApp(store: store, autoGuestWhenCloudMissing: false),
    );
    await tester.pumpAndSettle();

    expect(find.text('KOSH'), findsOneWidget);
    expect(find.text('Continue as Guest'), findsOneWidget);
    expect(find.text('Continue with Google'), findsOneWidget);
    expect(find.text('Sign In'), findsOneWidget);

    await tester.ensureVisible(find.text('Continue as Guest'));
    await tester.tap(find.text('Continue as Guest'));
    await tester.pump();
    await tester.pumpAndSettle(const Duration(seconds: 3));

    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Office lunch'), findsOneWidget);
  });
}
