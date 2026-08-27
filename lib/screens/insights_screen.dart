import 'package:flutter/material.dart';

import '../core/analytics/finance_engine.dart';
import '../core/theme/kosh_tokens.dart';
import '../models/spend_category.dart';
import '../shared/widgets/kosh_ds.dart';
import '../state/wallet_store.dart';
import '../widgets/month_chart.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  static const prompts = [
    'Why did I spend more this month?',
    'Can I afford a purchase based on current projected cash flow?',
    'How much could I save by reducing a category?',
    'Which recurring expenses contribute most to my monthly commitments?',
    'What should I watch this month?',
  ];

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Insights'),
        actions: [
          TextButton(
            onPressed: store.loadDemoMonth,
            child: const Text('Demo month'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: ListenableBuilder(
        listenable: store,
        builder: (context, _) {
          final snap = store.analytics;
          final slices = _sortedSlices(store.spendByCategory);
          final symbol = store.currencySymbol;

          if (slices.isEmpty && store.monthEntries.isEmpty) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Nothing to read yet',
                      style: text.headlineSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Add a few spends this month and Kosh will map budget room, category pressure, and cash-flow outlook.',
                      textAlign: TextAlign.center,
                      style: text.bodyMedium?.copyWith(
                        color: KoshTokens.textMuted,
                      ),
                    ),
                  ],
                ),
              ),
            );
          }

          final over = snap.budgetLeft < 0;
          final used = snap.budget <= 0
              ? 0.0
              : (snap.monthSpend / snap.budget).clamp(0.0, 1.5);

          return ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 36),
            children: [
              Text(
                over ? 'OVER BUDGET' : 'BUDGET ROOM',
                style: text.labelLarge?.copyWith(
                  letterSpacing: 1.2,
                  color: over ? KoshTokens.danger : KoshTokens.primary,
                ),
              ),
              const SizedBox(height: 6),
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: snap.budgetLeft.abs()),
                duration: KoshTokens.motion,
                curve: KoshTokens.curve,
                builder: (context, value, _) {
                  return Text(
                    '$symbol${value.round()}',
                    style: text.displayMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      height: 1.05,
                      color: over ? KoshTokens.danger : KoshTokens.text,
                    ),
                  );
                },
              ),
              const SizedBox(height: 6),
              Text(
                over
                    ? 'Spent $symbol${snap.monthSpend.round()} against a $symbol${snap.budget.round()} plan.'
                    : '$symbol${snap.budgetLeft.round()} left of $symbol${snap.budget.round()} · spent $symbol${snap.monthSpend.round()}',
                style: text.bodyMedium?.copyWith(color: KoshTokens.textMuted),
              ),
              const SizedBox(height: 18),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: used.clamp(0.0, 1.0),
                  minHeight: 6,
                  backgroundColor: KoshTokens.lift,
                  color: over
                      ? KoshTokens.danger
                      : used > 0.85
                      ? KoshTokens.warning
                      : KoshTokens.primary,
                ),
              ),
              const SizedBox(height: 28),
              _sectionLabel(context, 'THIS MONTH'),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _metric(
                      context,
                      label: 'In',
                      value: '$symbol${snap.monthIncome.round()}',
                      accent: KoshTokens.success,
                    ),
                  ),
                  Expanded(
                    child: _metric(
                      context,
                      label: 'Out',
                      value: '$symbol${snap.monthSpend.round()}',
                      accent: KoshTokens.danger,
                    ),
                  ),
                  Expanded(
                    child: _metric(
                      context,
                      label: 'Net',
                      value: '$symbol${snap.monthNet.round()}',
                      accent: snap.monthNet >= 0
                          ? KoshTokens.primary
                          : KoshTokens.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Text(
                '${snap.entryCount} entries · avg spend $symbol${snap.avgSpend.round()}'
                '${snap.topCategory.isEmpty ? '' : ' · top ${snap.topCategory}'}',
                style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
              ),
              const SizedBox(height: 28),
              _sectionLabel(context, 'HEALTH'),
              const SizedBox(height: 8),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: snap.health.score.toDouble()),
                    duration: KoshTokens.motion,
                    curve: KoshTokens.curve,
                    builder: (context, value, _) {
                      return Text(
                        '${value.round()}',
                        style: text.displaySmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1,
                        ),
                      );
                    },
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: Text(
                        'Ledger-only score · not credit',
                        style: text.bodySmall?.copyWith(
                          color: KoshTokens.textMuted,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              ...snap.health.reasons.take(4).map((reason) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 7),
                        decoration: const BoxDecoration(
                          color: KoshTokens.primary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(reason, style: text.bodyMedium)),
                    ],
                  ),
                );
              }),
              if (snap.recurringMonthly > 0) ...[
                const SizedBox(height: 4),
                Text(
                  'Committed recurring ≈ $symbol${snap.recurringMonthly.round()} / month',
                  style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
                ),
              ],
              if (slices.isNotEmpty) ...[
                const SizedBox(height: 28),
                _sectionLabel(context, 'WHERE IT WENT'),
                const SizedBox(height: 16),
                SizedBox(
                  height: 168,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 148,
                        child: MonthChart(
                          slices: Map.fromEntries(slices),
                          holeColor: Theme.of(context).scaffoldBackgroundColor,
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            for (final entry in slices.take(4))
                              _categoryLine(
                                context,
                                category: entry.key,
                                amount: entry.value,
                                total: snap.monthSpend,
                                symbol: symbol,
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in slices.skip(4))
                  _categoryBar(
                    context,
                    category: entry.key,
                    amount: entry.value,
                    total: snap.monthSpend,
                    symbol: symbol,
                  ),
              ],
              const SizedBox(height: 28),
              _sectionLabel(context, 'OUTLOOK'),
              const SizedBox(height: 6),
              Text(
                'Projected remaining after typical spend and recurring.',
                style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
              ),
              const SizedBox(height: 14),
              _outlookRow(context, symbol, [
                snap.forecast30,
                snap.forecast60,
                snap.forecast90,
              ]),
              const SizedBox(height: 32),
              _sectionLabel(context, 'ASK THE LEDGER'),
              const SizedBox(height: 6),
              Text(
                'Deterministic totals · explanation labeled AI',
                style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
              ),
              const SizedBox(height: 14),
              ...prompts.map((prompt) {
                return InkWell(
                  onTap: store.aiBusy ? null : () => store.ask(prompt),
                  borderRadius: BorderRadius.circular(8),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            prompt,
                            style: text.bodyLarge?.copyWith(
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_outward,
                          size: 18,
                          color: Theme.of(context).colorScheme.primary,
                        ),
                      ],
                    ),
                  ),
                );
              }),
              const Divider(height: 28, color: KoshTokens.line),
              if (store.aiBusy)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 12),
                  child: KoshLoadingState(label: 'Writing an explanation…'),
                ),
              if (store.aiError != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    store.aiError!,
                    style: text.bodyMedium?.copyWith(color: KoshTokens.danger),
                  ),
                ),
              if (store.lastAi != null) ...[
                Text(
                  store.lastAi!.question,
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  store.lastAi!.body,
                  style: text.bodyLarge?.copyWith(height: 1.45),
                ),
                if (store.lastAi!.fromModel) ...[
                  const SizedBox(height: 10),
                  Text(
                    'AI-assisted wording',
                    style: text.labelMedium?.copyWith(
                      color: KoshTokens.primary,
                    ),
                  ),
                ],
              ],
              const SizedBox(height: 28),
              Text(
                'Green room = still inside budget. Category bars show what is eating the month.',
                style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
              ),
            ],
          );
        },
      ),
    );
  }

  static List<MapEntry<SpendCategory, double>> _sortedSlices(
    Map<SpendCategory, double> raw,
  ) {
    final list = raw.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return list;
  }

  static Widget _sectionLabel(BuildContext context, String label) {
    return Text(
      label,
      style: Theme.of(context).textTheme.labelLarge?.copyWith(
        letterSpacing: 1.1,
        color: KoshTokens.textMuted,
      ),
    );
  }

  static Widget _metric(
    BuildContext context, {
    required String label,
    required String value,
    required Color accent,
  }) {
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: text.labelMedium?.copyWith(color: accent)),
        const SizedBox(height: 4),
        Text(
          value,
          style: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
        ),
      ],
    );
  }

  static Widget _categoryLine(
    BuildContext context, {
    required SpendCategory category,
    required double amount,
    required double total,
    required String symbol,
  }) {
    final pct = total <= 0 ? 0 : (amount / total * 100).round();
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: [
          Expanded(child: Text(category.label, style: text.bodyMedium)),
          Text(
            '$pct%',
            style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
          ),
        ],
      ),
    );
  }

  static Widget _categoryBar(
    BuildContext context, {
    required SpendCategory category,
    required double amount,
    required double total,
    required String symbol,
  }) {
    final pct = total <= 0 ? 0.0 : amount / total;
    final text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              Icon(category.icon, size: 16, color: KoshTokens.textMuted),
              const SizedBox(width: 8),
              Expanded(child: Text(category.label, style: text.bodyMedium)),
              Text(
                '$symbol${amount.round()}',
                style: text.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
              ),
            ],
          ),
          const SizedBox(height: 6),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: pct.clamp(0.0, 1.0),
              minHeight: 4,
              backgroundColor: KoshTokens.lift,
              color: Theme.of(
                context,
              ).colorScheme.primary.withValues(alpha: 0.85),
            ),
          ),
        ],
      ),
    );
  }

  static Widget _outlookRow(
    BuildContext context,
    String symbol,
    List<ForecastWindow> windows,
  ) {
    final text = Theme.of(context).textTheme;
    return Row(
      children: [
        for (var i = 0; i < windows.length; i++) ...[
          if (i > 0)
            Container(
              width: 1,
              height: 56,
              margin: const EdgeInsets.symmetric(horizontal: 12),
              color: KoshTokens.line,
            ),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${windows[i].days}d',
                  style: text.labelMedium?.copyWith(
                    color: KoshTokens.textMuted,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  '$symbol${windows[i].projectedRemaining.round()}',
                  style: text.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: windows[i].projectedRemaining < 0
                        ? KoshTokens.danger
                        : KoshTokens.text,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
