import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kosh/app.dart';
import 'package:kosh/state/wallet_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('first launch shows demo ledger and add button', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = WalletStore();
    await store.hydrate();

    await tester.pumpWidget(KoshApp(store: store));
    await tester.pumpAndSettle();

    expect(find.text('Kosh'), findsOneWidget);
    expect(find.text('Office lunch'), findsOneWidget);
    expect(find.text('Add'), findsOneWidget);
    expect(find.text('Insights'), findsOneWidget);
  });

  testWidgets('search filters the month list', (tester) async {
    SharedPreferences.setMockInitialValues({});
    final store = WalletStore();
    await store.hydrate();

    await tester.pumpWidget(KoshApp(store: store));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'metro');
    await tester.pumpAndSettle();

    expect(find.text('Namma Metro'), findsOneWidget);
    expect(find.text('Office lunch'), findsNothing);
  });
}
