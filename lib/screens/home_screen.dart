import 'package:flutter/material.dart';

import '../core/analytics/finance_engine.dart';
import '../core/theme/kosh_tokens.dart';
import '../features/social/state/social_store.dart';
import '../features/splitting/domain/split_engine.dart';
import '../models/money_entry.dart';
import '../models/spend_category.dart';
import '../shared/widgets/kosh_ds.dart';
import '../state/wallet_store.dart';
import '../widgets/balance_hero.dart';
import '../widgets/entry_tile.dart';
import '../widgets/kosh_chrome.dart';
import '../widgets/month_chrome.dart';
import 'add_entry_screen.dart';
import 'entry_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _search = TextEditingController();
  String _filter = 'all';
  SpendCategory? _category;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  Future<void> _delete(BuildContext context, String id) async {
    final store = WalletScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final removed = await store.remove(id);
    if (!mounted || removed == null) {
      return;
    }
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Removed ${removed.note.isEmpty ? removed.displayName : removed.note}',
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
          var items = store.filterMonth(
            query: _search.text,
            category: _category,
            kind: _filter == 'in'
                ? EntryKind.income
                : _filter == 'out'
                ? EntryKind.spend
                : null,
          );
          final notes = items
              .map((e) => e.note.isEmpty ? e.category.label : e.note)
              .take(4)
              .toList();
          final snap = store.analytics;
          final wide = MediaQuery.sizeOf(context).width >= 900;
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
                        MaterialPageRoute(
                          builder: (_) => const AddEntryScreen(),
                        ),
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
                        hintText: 'Search notes, merchants, or categories',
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
                      runSpacing: 8,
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
                    if (store.showOnboarding) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: ActionChip(
                          avatar: const Icon(Icons.auto_awesome, size: 16),
                          label: const Text('Explore Demo'),
                          onPressed: () async {
                            await store.loadDemoMonth();
                            await store.dismissOnboarding();
                          },
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    if (wide)
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(flex: 3, child: _hero(store)),
                          const SizedBox(width: 12),
                          Expanded(child: _health(snap, store.currencySymbol)),
                        ],
                      )
                    else ...[
                      _hero(store),
                      const SizedBox(height: 12),
                      _health(snap, store.currencySymbol),
                    ],
                    const SizedBox(height: 12),
                    _socialStrip(context),
                    const SizedBox(height: 12),
                    QuickStatGrid(
                      symbol: store.currencySymbol,
                      count: store.monthEntries.length,
                      avgSpend: store.avgSpend,
                      topCategory: store.topCategoryLabel,
                      budgetLeft: store.budgetLeft,
                    ),
                    const SizedBox(height: 12),
                    KoshCard(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KoshSectionHeader(
                            title: 'Upcoming commitments',
                            caption:
                                '${store.currencySymbol}${snap.recurringMonthly.round()} already locked this month',
                          ),
                          const SizedBox(height: 8),
                          if (snap.upcomingRecurring.isEmpty)
                            const Text('No active recurring rules.')
                          else
                            ...snap.upcomingRecurring.map(
                              (rule) => ListTile(
                                contentPadding: EdgeInsets.zero,
                                leading: Icon(rule.category.icon),
                                title: Text(rule.merchant),
                                subtitle: Text(
                                  'Due ${rule.nextDue.day}/${rule.nextDue.month}',
                                ),
                                trailing: Text(
                                  '${store.currencySymbol}${rule.amount.round()}',
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: [
                        for (final cat in SpendCategory.values)
                          FilterChip(
                            label: Text(cat.label),
                            selected: _category == cat,
                            onSelected: (on) =>
                                setState(() => _category = on ? cat : null),
                          ),
                      ],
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
                                builder: (_) => EntryDetailScreen(entry: entry),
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

  Widget _hero(WalletStore store) {
    return BalanceHero(
      symbol: store.currencySymbol,
      net: store.monthNet,
      income: store.monthIncome,
      spend: store.monthSpend,
      allTime: store.allTimeNet,
      budget: store.monthlyBudget,
      budgetUsed: store.budgetUsed,
      dailySpend: store.dailySpendSeries,
    );
  }

  Widget _socialStrip(BuildContext context) {
    final social = SocialScope.of(context);
    return ListenableBuilder(
      listenable: social,
      builder: (context, _) {
        final bal = social.balances;
        final peopleOwed = bal.perPerson.where((p) => p.paise > 0).length;
        return Row(
          children: [
            Expanded(
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: () {
                  // People is tab index 1; surface as a hint via snack if embedded.
                },
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'YOU ARE OWED',
                          style: Theme.of(context).textTheme.labelLarge,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          Money.formatPaise(bal.owedToMe),
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: KoshTokens.success),
                        ),
                        Text(
                          peopleOwed == 0
                              ? 'No open claims'
                              : '$peopleOwed people',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'YOU OWE',
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        Money.formatPaise(bal.owedByMe),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: KoshTokens.danger),
                      ),
                      Text(
                        social.syncLabel,
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _health(AnalyticsSnapshot snap, String symbol) {
    return KoshCard(
      color: Theme.of(context).colorScheme.primaryContainer,
      semanticLabel: 'Financial health ${snap.health.score}',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Financial health',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 4),
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: snap.health.score.toDouble()),
            duration: KoshTokens.motion,
            curve: KoshTokens.curve,
            builder: (context, value, _) {
              return Text(
                '${value.round()}',
                style: Theme.of(
                  context,
                ).textTheme.displaySmall?.copyWith(fontWeight: FontWeight.w800),
              );
            },
          ),
          Text(
            'Not a credit score. Derived from this ledger only.',
            style: Theme.of(context).textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          Text(
            'Savings $symbol${snap.monthNet.round()} · committed $symbol${snap.recurringMonthly.round()}',
          ),
          const SizedBox(height: 8),
          ...snap.health.reasons
              .take(3)
              .map(
                (reason) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $reason'),
                ),
              ),
        ],
      ),
    );
  }
}
