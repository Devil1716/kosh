import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kosh/core/theme/kosh_theme.dart';
import 'package:kosh/features/friends/presentation/people_screen.dart';
import 'package:kosh/features/settlements/domain/balance_engine.dart';
import 'package:kosh/features/settlements/presentation/settle_up_screen.dart';
import 'package:kosh/features/social/data/demo_social.dart';
import 'package:kosh/features/social/state/social_store.dart';
import 'package:kosh/features/splitting/presentation/split_bill_screen.dart';
import 'package:kosh/state/wallet_store.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(WalletStore, SocialStore)> boot() async {
    SharedPreferences.setMockInitialValues({});
    final wallet = WalletStore();
    final social = SocialStore();
    await wallet.hydrate();
    await social.hydrate();
    expect(social.users, isNotEmpty);
    return (wallet, social);
  }

  Widget wrap(WalletStore wallet, SocialStore social, Widget home) {
    return WalletScope(
      store: wallet,
      child: SocialScope(
        store: social,
        child: MaterialApp(theme: KoshTheme.dark(), home: home),
      ),
    );
  }

  testWidgets('people screen shows demo friends and groups', (tester) async {
    final bootstrapped = await boot();
    expect(bootstrapped.$2.groups.map((g) => g.name), contains('Goa Trip'));
    await tester.pumpWidget(
      wrap(bootstrapped.$1, bootstrapped.$2, const PeopleScreen()),
    );
    await tester.pumpAndSettle();
    expect(find.text('Arjun'), findsWidgets);
    expect(find.text('Split'), findsWidgets);
    await tester.scrollUntilVisible(
      find.text('Goa Trip'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    expect(find.text('Goa Trip'), findsOneWidget);
  });

  testWidgets('split bill equal dinner reconciles to 600', (tester) async {
    final bootstrapped = await boot();
    await tester.pumpWidget(
      wrap(
        bootstrapped.$1,
        bootstrapped.$2,
        const SplitBillScreen(
          participantIds: [
            DemoSocial.youId,
            DemoSocial.arjun,
            DemoSocial.rahul,
            DemoSocial.priya,
          ],
          groupId: 'goa-trip',
          title: 'Dinner',
          rupees: 2400,
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Create Split'), findsOneWidget);
    expect(find.textContaining('₹600'), findsWidgets);
  });

  testWidgets('mock settle up reaches confirmed', (tester) async {
    final bootstrapped = await boot();
    const suggestion = SettlementSuggestion(
      fromId: DemoSocial.youId,
      toId: DemoSocial.arjun,
      paise: 100000,
    );
    await tester.pumpWidget(
      wrap(
        bootstrapped.$1,
        bootstrapped.$2,
        const SettleUpScreen(suggestion: suggestion),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Google Pay'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    expect(find.text('Payment confirmed'), findsOneWidget);
  });
}
