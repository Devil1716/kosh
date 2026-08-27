import 'package:flutter/material.dart';

import '../core/analytics/finance_engine.dart';
import '../models/money_entry.dart';
import '../models/spend_category.dart';
import '../shared/widgets/kosh_ds.dart';
import '../state/wallet_store.dart';
import '../widgets/kosh_chrome.dart';

class PlanScreen extends StatelessWidget {
  const PlanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Plan'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Recurring'),
              Tab(text: 'Goals'),
            ],
          ),
        ),
        body: const TabBarView(children: [_RecurringPane(), _GoalsPane()]),
      ),
    );
  }
}

class _RecurringPane extends StatelessWidget {
  const _RecurringPane();

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        final monthly = store.analytics.recurringMonthly;
        final annual = monthly * 12;
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            KoshInsightCard(
              title: 'Committed spend',
              body:
                  '${store.currencySymbol}${monthly.round()} of your expected monthly spending is already committed. Annualized: ${store.currencySymbol}${annual.round()}. Calculated from active recurring rules.',
            ),
            const SizedBox(height: 12),
            Align(
              alignment: Alignment.centerLeft,
              child: KoshButton(
                label: 'Add rule',
                icon: Icons.add,
                tonal: true,
                onPressed: () => _editRule(context, store, null),
              ),
            ),
            const SizedBox(height: 12),
            if (store.recurring.isEmpty)
              KoshEmptyState(
                title: 'No recurring payments yet.',
                action: KoshButton(
                  label: 'Use demo rules',
                  tonal: true,
                  onPressed: store.loadDemoMonth,
                ),
              )
            else
              ...store.recurring.map((rule) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KoshCard(
                    onTap: () => _editRule(context, store, rule),
                    child: Row(
                      children: [
                        Icon(rule.category.icon),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                rule.merchant,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                '${rule.interval.name} · next ${rule.nextDue.day}/${rule.nextDue.month}',
                              ),
                            ],
                          ),
                        ),
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.end,
                          children: [
                            Text(
                              '${store.currencySymbol}${rule.amount.round()}',
                            ),
                            Switch(
                              value: rule.active,
                              onChanged: (on) => store.upsertRecurring(
                                rule.copyWith(active: on),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<void> _editRule(
    BuildContext context,
    WalletStore store,
    RecurringRule? existing,
  ) async {
    final merchant = TextEditingController(text: existing?.merchant ?? '');
    final amount = TextEditingController(
      text: existing == null ? '' : existing.amount.toStringAsFixed(0),
    );
    var interval = existing?.interval ?? Recurrence.monthly;
    var category = existing?.category ?? SpendCategory.bills;
    var due = existing?.nextDue ?? DateTime.now();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setModal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SectionHeader(title: 'Recurring payment'),
                  TextField(
                    controller: merchant,
                    decoration: const InputDecoration(labelText: 'Merchant'),
                  ),
                  TextField(
                    controller: amount,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Amount'),
                  ),
                  DropdownButton<Recurrence>(
                    value: interval,
                    isExpanded: true,
                    items: Recurrence.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.name),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setModal(() => interval = value ?? interval),
                  ),
                  DropdownButton<SpendCategory>(
                    value: category,
                    isExpanded: true,
                    items: SpendCategory.values
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value.label),
                          ),
                        )
                        .toList(),
                    onChanged: (value) =>
                        setModal(() => category = value ?? category),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('Next due ${due.day}/${due.month}'),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: due,
                        firstDate: DateTime(2020),
                        lastDate: DateTime.now().add(const Duration(days: 400)),
                      );
                      if (picked != null) setModal(() => due = picked);
                    },
                  ),
                  const SizedBox(height: 8),
                  KoshButton(
                    label: 'Save',
                    onPressed: () async {
                      final parsed = double.tryParse(amount.text.trim());
                      if (merchant.text.trim().isEmpty || parsed == null) {
                        return;
                      }
                      await store.upsertRecurring(
                        RecurringRule(
                          id: existing?.id ?? store.nextId(),
                          merchant: merchant.text.trim(),
                          amount: parsed,
                          interval: interval,
                          nextDue: due,
                          category: category,
                          active: existing?.active ?? true,
                        ),
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class _GoalsPane extends StatelessWidget {
  const _GoalsPane();

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return ListenableBuilder(
      listenable: store,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: KoshButton(
                label: 'New goal',
                icon: Icons.flag_outlined,
                tonal: true,
                onPressed: () => _editGoal(context, store, null),
              ),
            ),
            const SizedBox(height: 12),
            if (store.goals.isEmpty)
              const KoshEmptyState(
                title: 'Set an emergency fund, laptop, or trip.',
              )
            else
              ...store.goals.map((goal) {
                final need = store.engine.requiredMonthlyForGoal(
                  goal,
                  DateTime.now(),
                );
                final onTrack = store.engine.goalOnTrack(goal, DateTime.now());
                final projected = store.engine.projectedGoalDate(goal);
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: KoshCard(
                    onTap: () => _editGoal(context, store, goal),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          goal.name,
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 8),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(99),
                          child: LinearProgressIndicator(
                            value: goal.progress.clamp(0, 1),
                            minHeight: 10,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${store.currencySymbol}${goal.currentAmount.round()} of ${store.currencySymbol}${goal.targetAmount.round()}',
                        ),
                        Text(
                          'Need ${store.currencySymbol}${need.round()}/mo · contributing ${store.currencySymbol}${goal.monthlyContribution.round()}',
                        ),
                        Text(
                          onTrack
                              ? 'Current trajectory is sufficient.'
                              : 'Raise the monthly contribution to stay on the target date.',
                        ),
                        if (projected != null)
                          Text(
                            'Projected ${projected.month}/${projected.year} if the contribution holds.',
                          ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: () =>
                                store.contributeGoal(goal.id, 1000),
                            child: const Text('Add 1,000'),
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
          ],
        );
      },
    );
  }

  Future<void> _editGoal(
    BuildContext context,
    WalletStore store,
    MoneyGoal? existing,
  ) async {
    final name = TextEditingController(
      text: existing?.name ?? 'Emergency fund',
    );
    final target = TextEditingController(
      text: existing == null
          ? '50000'
          : existing.targetAmount.toStringAsFixed(0),
    );
    final current = TextEditingController(
      text: existing == null ? '0' : existing.currentAmount.toStringAsFixed(0),
    );
    final monthly = TextEditingController(
      text: existing == null
          ? '5000'
          : existing.monthlyContribution.toStringAsFixed(0),
    );
    var date =
        existing?.targetDate ?? DateTime.now().add(const Duration(days: 180));
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) {
        return Padding(
          padding: EdgeInsets.only(
            left: 16,
            right: 16,
            bottom: MediaQuery.viewInsetsOf(context).bottom + 16,
          ),
          child: StatefulBuilder(
            builder: (context, setModal) {
              return Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const SectionHeader(title: 'Goal'),
                  TextField(
                    controller: name,
                    decoration: const InputDecoration(labelText: 'Name'),
                  ),
                  TextField(
                    controller: target,
                    decoration: const InputDecoration(labelText: 'Target'),
                  ),
                  TextField(
                    controller: current,
                    decoration: const InputDecoration(
                      labelText: 'Saved so far',
                    ),
                  ),
                  TextField(
                    controller: monthly,
                    decoration: const InputDecoration(
                      labelText: 'Monthly contribution',
                    ),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      'Target ${date.day}/${date.month}/${date.year}',
                    ),
                    onTap: () async {
                      final picked = await showDatePicker(
                        context: context,
                        initialDate: date,
                        firstDate: DateTime.now(),
                        lastDate: DateTime.now().add(
                          const Duration(days: 2000),
                        ),
                      );
                      if (picked != null) setModal(() => date = picked);
                    },
                  ),
                  KoshButton(
                    label: 'Save goal',
                    onPressed: () async {
                      final t = double.tryParse(target.text.trim());
                      final c = double.tryParse(current.text.trim());
                      final m = double.tryParse(monthly.text.trim());
                      if (t == null || c == null || m == null) return;
                      await store.upsertGoal(
                        MoneyGoal(
                          id: existing?.id ?? store.nextId(),
                          name: name.text.trim(),
                          targetAmount: t,
                          currentAmount: c,
                          targetDate: date,
                          monthlyContribution: m,
                        ),
                      );
                      if (context.mounted) Navigator.pop(context);
                    },
                  ),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

class ForecastBlock extends StatelessWidget {
  const ForecastBlock({super.key, required this.window, required this.symbol});

  final ForecastWindow window;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    return KoshCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KoshSectionHeader(
            title: '${window.days}-day estimate',
            caption:
                'Scaled from the last 30 days of ledger activity plus recurring rules. Not advice.',
          ),
          const SizedBox(height: 8),
          Text('Expected income: $symbol${window.expectedIncome.round()}'),
          Text('Recurring payments: $symbol${window.recurring.round()}'),
          Text('Typical spending: $symbol${window.typicalSpend.round()}'),
          Text(
            'Projected remaining: $symbol${window.projectedRemaining.round()}',
            style: const TextStyle(fontWeight: FontWeight.w800),
          ),
        ],
      ),
    );
  }
}
