import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../state/wallet_store.dart';
import '../widgets/balance_hero.dart';
import '../widgets/entry_tile.dart';
import 'add_entry_screen.dart';
import 'insights_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    final monthLabel = DateFormat('MMMM y').format(store.focusedMonth);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Kosh'),
        actions: [
          IconButton(
            tooltip: 'Insights',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const InsightsScreen()),
              );
            },
            icon: const Icon(Icons.pie_chart_outline),
          ),
          IconButton(
            tooltip: 'Settings',
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute(builder: (_) => const SettingsScreen()),
              );
            },
            icon: const Icon(Icons.tune),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.of(context).push(
            MaterialPageRoute(builder: (_) => const AddEntryScreen()),
          );
        },
        icon: const Icon(Icons.add),
        label: const Text('Add'),
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final items = store.monthEntries;
          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 100),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => store.shiftMonth(-1),
                    icon: const Icon(Icons.chevron_left),
                  ),
                  Expanded(
                    child: Text(
                      monthLabel,
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ),
                  IconButton(
                    onPressed: () => store.shiftMonth(1),
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              BalanceHero(
                symbol: store.currencySymbol,
                net: store.monthNet,
                income: store.monthIncome,
                spend: store.monthSpend,
                allTime: store.allTimeNet,
              ),
              const SizedBox(height: 24),
              Text('This month', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (items.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 32),
                  child: Text('No entries yet. Add your first one.'),
                )
              else
                ...items.map(
                  (entry) => EntryTile(
                    entry: entry,
                    symbol: store.currencySymbol,
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(
                          builder: (_) => AddEntryScreen(existing: entry),
                        ),
                      );
                    },
                    onDelete: () => store.remove(entry.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
