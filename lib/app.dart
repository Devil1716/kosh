import 'package:flutter/material.dart';

import 'screens/add_entry_screen.dart';
import 'screens/home_screen.dart';
import 'screens/insights_screen.dart';
import 'screens/settings_screen.dart';
import 'state/wallet_store.dart';
import 'theme/kosh_theme.dart';

class KoshApp extends StatelessWidget {
  const KoshApp({super.key, required this.store});

  final WalletStore store;

  @override
  Widget build(BuildContext context) {
    return WalletScope(
      store: store,
      child: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          return MaterialApp(
            title: 'Kosh',
            debugShowCheckedModeBanner: false,
            theme: KoshTheme.light(),
            darkTheme: KoshTheme.dark(),
            themeMode: store.themeMode,
            home: const KoshShell(),
          );
        },
      ),
    );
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
    return Scaffold(
      body: IndexedStack(
        index: _index,
        children: const [
          HomeScreen(),
          InsightsScreen(),
          SettingsScreen(),
        ],
      ),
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
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (value) => setState(() => _index = value),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Ledger',
          ),
          NavigationDestination(
            icon: Icon(Icons.pie_chart_outline),
            selectedIcon: Icon(Icons.pie_chart),
            label: 'Insights',
          ),
          NavigationDestination(
            icon: Icon(Icons.tune_outlined),
            selectedIcon: Icon(Icons.tune),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}
