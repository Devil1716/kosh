import 'package:flutter/material.dart';

import '../models/money_entry.dart';
import '../state/wallet_store.dart';
import '../widgets/balance_hero.dart';
import '../widgets/entry_tile.dart';
import '../widgets/kosh_chrome.dart';
import '../widgets/month_chrome.dart';
import 'add_entry_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String _filter = 'all';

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
        content: Text(
          'Removed ${removed.note.isEmpty ? removed.category.label : removed.note}',
        ),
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
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          var items = store.searchMonth(_search.text);
          if (_filter == 'in') {
            items = items.where((e) => e.isIncome).toList();
          } else if (_filter == 'out') {
            items = items.where((e) => !e.isIncome).toList();
          }
          final notes = items
              .map((e) => e.note.isEmpty ? e.category.label : e.note)
              .take(4)
              .toList();
          return CustomScrollView(
            slivers: [
              SliverAppBar(
                pinned: true,
                title: const KoshBrandMark(compact: true),
                actions: [
                  IconButton.filledTonal(
                    tooltip: 'Quick add',
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute(builder: (_) => const AddEntryScreen()),
                      );
                    },
                    icon: const Icon(Icons.add),
                  ),
                  const SizedBox(width: 8),
                ],
                bottom: PreferredSize(
                  preferredSize: const Size.fromHeight(72),
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      controller: _search,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: 'Search notes or categories',
                        prefixIcon: const Icon(Icons.search),
                        suffixIcon: _search.text.isEmpty
                            ? const Icon(Icons.tune)
                            : IconButton(
                                onPressed: () {
                                  _search.clear();
                                  setState(() {});
                                },
                                icon: const Icon(Icons.close),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 110),
                sliver: SliverList.list(
                  children: [
                    MonthSwitcher(
                      month: store.focusedMonth,
                      onPrev: () => store.shiftMonth(-1),
                      onNext: () => store.shiftMonth(1),
                    ),
                    const SizedBox(height: 12),
                    WeekStrip(
                      month: store.focusedMonth,
                      activeDays: store.activeDays,
                    ),
                    const SizedBox(height: 12),
                    if (notes.isNotEmpty) RecentRibbon(notes: notes),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        FilterChip(
                          label: const Text('All'),
                          selected: _filter == 'all',
                          onSelected: (_) => setState(() => _filter = 'all'),
                        ),
                        FilterChip(
                          avatar: const Icon(Icons.south_west, size: 16),
                          label: const Text('Spend'),
                          selected: _filter == 'out',
                          onSelected: (_) => setState(() => _filter = 'out'),
                        ),
                        FilterChip(
                          avatar: const Icon(Icons.north_east, size: 16),
                          label: const Text('Income'),
                          selected: _filter == 'in',
                          onSelected: (_) => setState(() => _filter = 'in'),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    BalanceHero(
                      symbol: store.currencySymbol,
                      net: store.monthNet,
                      income: store.monthIncome,
                      spend: store.monthSpend,
                      allTime: store.allTimeNet,
                      budget: store.monthlyBudget,
                      budgetUsed: store.budgetUsed,
                      dailySpend: store.dailySpendSeries,
                    ),
                    const SizedBox(height: 12),
                    QuickStatGrid(
                      symbol: store.currencySymbol,
                      count: store.monthEntries.length,
                      avgSpend: store.avgSpend,
                      topCategory: store.topCategoryLabel,
                      budgetLeft: store.budgetLeft,
                    ),
                    const SizedBox(height: 16),
                    SectionHeader(
                      title: 'This month',
                      caption: '${items.length} visible rows',
                      trailing: Badge(
                        label: Text('${store.monthEntries.length}'),
                        child: const Icon(Icons.list_alt),
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (items.isEmpty)
                      EmptyLedger(
                        searching: _search.text.trim().isNotEmpty,
                        onDemo: store.loadDemoMonth,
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
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}
