import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'core/theme/kosh_theme.dart';
import 'features/auth/presentation/guest_migration_sheet.dart';
import 'features/auth/presentation/login_screen.dart';
import 'features/auth/state/auth_controller.dart';
import 'features/auth/domain/auth_models.dart';
import 'features/friends/presentation/people_screen.dart';
import 'features/social/state/social_providers.dart';
import 'features/social/state/social_store.dart';
import 'features/splitting/presentation/split_bill_screen.dart';
import 'screens/add_entry_screen.dart';
import 'screens/home_screen.dart';
import 'screens/insights_screen.dart';
import 'screens/plan_screen.dart';
import 'screens/settings_screen.dart';
import 'shared/widgets/kosh_ds.dart';
import 'state/wallet_store.dart';
import 'widgets/kosh_chrome.dart';

class KoshApp extends StatefulWidget {
  const KoshApp({
    super.key,
    required this.store,
    this.social,
    this.auth,
    this.autoGuestWhenCloudMissing = false,
  });

  final WalletStore store;
  final SocialStore? social;
  final AuthController? auth;

  /// When true and Firebase is missing, skip the login gate (widget tests).
  /// Production always shows login until the user continues as guest or signs in.
  final bool autoGuestWhenCloudMissing;

  @override
  State<KoshApp> createState() => _KoshAppState();
}

class _KoshAppState extends State<KoshApp> {
  late final SocialStore _social;
  late final AuthController _auth;
  final _navKey = GlobalKey<NavigatorState>();
  bool _migrationShown = false;

  @override
  void initState() {
    super.initState();
    _social = widget.social ?? SocialStore();
    _auth =
        widget.auth ?? AuthController(wallet: widget.store, social: _social);
    if (!_social.ready) {
      _social.hydrate();
    }
    if (_auth.phase == AuthPhase.unknown) {
      _auth.bootstrap(autoGuestIfOffline: widget.autoGuestWhenCloudMissing);
    }
    _auth.addListener(_onAuth);
  }

  void _onAuth() {
    if (!mounted) return;
    if (_auth.pendingMigrationOffer && !_migrationShown) {
      _migrationShown = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final navContext = _navKey.currentContext;
        if (navContext == null || !mounted || !_auth.pendingMigrationOffer) {
          return;
        }
        showModalBottomSheet<void>(
          context: navContext,
          isScrollControlled: true,
          backgroundColor: Theme.of(navContext).colorScheme.surface,
          builder: (_) =>
              AuthScope(controller: _auth, child: const GuestMigrationSheet()),
        ).whenComplete(() => _migrationShown = false);
      });
    }
    setState(() {});
  }

  @override
  void dispose() {
    _auth.removeListener(_onAuth);
    if (widget.auth == null) {
      _auth.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ProviderScope(
      overrides: [socialStoreProvider.overrideWith((ref) => _social)],
      child: WalletScope(
        store: widget.store,
        child: SocialScope(
          store: _social,
          child: AuthScope(
            controller: _auth,
            child: ListenableBuilder(
              listenable: Listenable.merge([widget.store, _social, _auth]),
              builder: (context, _) {
                return MaterialApp(
                  title: 'Kosh',
                  navigatorKey: _navKey,
                  debugShowCheckedModeBanner: false,
                  theme: KoshTheme.light(),
                  darkTheme: KoshTheme.dark(),
                  themeMode: widget.store.themeMode,
                  home: _home(),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Widget _home() {
    if (!widget.store.ready ||
        _auth.phase == AuthPhase.unknown ||
        _auth.phase == AuthPhase.loading) {
      return const _BootScreen();
    }
    if (_auth.phase == AuthPhase.signedOut) {
      return const LoginScreen();
    }
    if (widget.store.locked) {
      return const LockScreen();
    }
    return const KoshShell();
  }
}

class _BootScreen extends StatelessWidget {
  const _BootScreen();

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            KoshBrandMark(),
            SizedBox(height: 24),
            SizedBox(width: 220, child: LinearProgressIndicator(minHeight: 8)),
            SizedBox(height: 12),
            Chip(
              avatar: Icon(Icons.hourglass_bottom, size: 16),
              label: Text('Loading ledger…'),
            ),
          ],
        ),
      ),
    );
  }
}

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  final _pin = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _pin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const KoshBrandMark(),
                const SizedBox(height: 16),
                const Text('Enter your app PIN. This is not a bank login.'),
                const SizedBox(height: 12),
                TextField(
                  controller: _pin,
                  obscureText: true,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'PIN',
                    errorText: _error,
                  ),
                  onSubmitted: (_) => _try(store),
                ),
                const SizedBox(height: 16),
                KoshButton(label: 'Unlock', onPressed: () => _try(store)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _try(WalletStore store) {
    setState(() {
      _error = store.unlock(_pin.text.trim()) ? null : 'PIN did not match.';
    });
  }
}

class KoshShell extends StatefulWidget {
  const KoshShell({super.key});

  @override
  State<KoshShell> createState() => _KoshShellState();
}

class _KoshShellState extends State<KoshShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final pages = [
      const HomeScreen(),
      _index == 1 ? const PeopleScreen() : const SizedBox.shrink(),
      const InsightsScreen(),
      const PlanScreen(),
      _index == 4 ? const SettingsScreen() : const SizedBox.shrink(),
    ];
    final destinations = [
      NavigationDestination(
        icon: Badge(
          isLabelVisible: store.monthEntries.isNotEmpty,
          label: Text('${store.monthEntries.length}'),
          child: const Icon(Icons.account_balance_wallet_outlined),
        ),
        selectedIcon: const Icon(Icons.account_balance_wallet),
        label: 'Ledger',
      ),
      const NavigationDestination(
        icon: Icon(Icons.group_outlined),
        selectedIcon: Icon(Icons.group),
        label: 'People',
      ),
      const NavigationDestination(
        icon: Icon(Icons.pie_chart_outline),
        selectedIcon: Icon(Icons.pie_chart),
        label: 'Insights',
      ),
      const NavigationDestination(
        icon: Icon(Icons.event_repeat_outlined),
        selectedIcon: Icon(Icons.event_repeat),
        label: 'Plan',
      ),
      const NavigationDestination(
        icon: Icon(Icons.tune_outlined),
        selectedIcon: Icon(Icons.tune),
        label: 'Settings',
      ),
    ];
    const rail = [
      NavigationRailDestination(
        icon: Icon(Icons.account_balance_wallet_outlined),
        selectedIcon: Icon(Icons.account_balance_wallet),
        label: Text('Ledger'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.group_outlined),
        selectedIcon: Icon(Icons.group),
        label: Text('People'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.pie_chart_outline),
        selectedIcon: Icon(Icons.pie_chart),
        label: Text('Insights'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.event_repeat_outlined),
        selectedIcon: Icon(Icons.event_repeat),
        label: Text('Plan'),
      ),
      NavigationRailDestination(
        icon: Icon(Icons.tune_outlined),
        selectedIcon: Icon(Icons.tune),
        label: Text('Settings'),
      ),
    ];
    final body = IndexedStack(index: _index, children: pages);
    return Scaffold(
      extendBody: !wide,
      body: wide
          ? Row(
              children: [
                NavigationRail(
                  selectedIndex: _index,
                  onDestinationSelected: (value) =>
                      setState(() => _index = value),
                  labelType: NavigationRailLabelType.all,
                  destinations: rail,
                ),
                const VerticalDivider(width: 1),
                Expanded(child: body),
              ],
            )
          : body,
      floatingActionButton: _index == 0
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AddEntryScreen()),
                );
              },
              icon: const Icon(Icons.add),
              label: const Text('Add'),
            )
          : _index == 1
          ? FloatingActionButton.extended(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const SplitBillScreen()),
                );
              },
              icon: const Icon(Icons.call_split),
              label: const Text('Split'),
            )
          : null,
      bottomNavigationBar: wide
          ? null
          : NavigationBar(
              selectedIndex: _index,
              onDestinationSelected: (value) => setState(() => _index = value),
              destinations: destinations,
            ),
    );
  }
}
