import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../state/wallet_store.dart';
import '../widgets/balance_hero.dart';
import '../widgets/entry_tile.dart';
import 'add_entry_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _delete(BuildContext context, String id) async {
    final store = WalletScope.of(context);
    final removed = await store.remove(id);
    if (!mounted || removed == null) {
      return;
    }
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Removed ${removed.note.isEmpty ? removed.category.label : removed.note}'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () => store.restore(removed),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Kosh')),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final monthLabel = DateFormat('MMMM y').format(store.focusedMonth);
          final items = store.searchMonth(_search.text);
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
                budget: store.monthlyBudget,
                budgetUsed: store.budgetUsed,
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.search),
                  hintText: 'Search notes or categories',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 20),
              Text('This month', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 12),
              if (items.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 32),
                  child: Column(
                    children: [
                      Text(
                        _search.text.trim().isEmpty
                            ? 'No entries yet. Tap Add to record one.'
                            : 'Nothing matches that search.',
                        textAlign: TextAlign.center,
                      ),
                      if (_search.text.trim().isEmpty) ...[
                        const SizedBox(height: 12),
                        FilledButton.tonal(
                          onPressed: store.loadDemoMonth,
                          child: const Text('Load demo month'),
                        ),
                      ],
                    ],
                  ),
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
                    onDelete: () => _delete(context, entry.id),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}
