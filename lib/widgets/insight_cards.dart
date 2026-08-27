import 'package:flutter/material.dart';

import '../core/theme/kosh_tokens.dart';
import '../models/spend_category.dart';
import 'month_chart.dart';

/// Quiet budget pulse used by older call sites; Insights now inlines a richer hero.
class InsightKpiCard extends StatelessWidget {
  const InsightKpiCard({
    super.key,
    required this.symbol,
    required this.leftover,
    required this.spent,
    required this.budget,
  });

  final String symbol;
  final double leftover;
  final double spent;
  final double budget;

  @override
  Widget build(BuildContext context) {
    final ok = leftover >= 0;
    final used = budget <= 0 ? 0.0 : (spent / budget).clamp(0.0, 1.0);
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          ok ? 'BUDGET ROOM' : 'OVER BUDGET',
          style: text.labelLarge?.copyWith(
            letterSpacing: 1.1,
            color: ok ? KoshTokens.primary : KoshTokens.danger,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '$symbol${leftover.abs().round()}',
          style: text.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 4),
        Text(
          'Spent $symbol${spent.round()} of $symbol${budget.round()}',
          style: text.bodySmall?.copyWith(color: KoshTokens.textMuted),
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(99),
          child: LinearProgressIndicator(
            value: used,
            minHeight: 6,
            backgroundColor: KoshTokens.lift,
            color: ok ? KoshTokens.primary : KoshTokens.danger,
          ),
        ),
      ],
    );
  }
}

class CategorySplitCard extends StatelessWidget {
  const CategorySplitCard({
    super.key,
    required this.slices,
    required this.symbol,
    required this.total,
  });

  final Map<SpendCategory, double> slices;
  final String symbol;
  final double total;

  @override
  Widget build(BuildContext context) {
    final ordered = slices.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'WHERE IT WENT',
          style: text.labelLarge?.copyWith(
            letterSpacing: 1.1,
            color: KoshTokens.textMuted,
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 160,
          child: MonthChart(
            slices: slices,
            holeColor: Theme.of(context).scaffoldBackgroundColor,
          ),
        ),
        const SizedBox(height: 16),
        for (final item in ordered)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Column(
              children: [
                Row(
                  children: [
                    Icon(item.key.icon, size: 16, color: KoshTokens.textMuted),
                    const SizedBox(width: 8),
                    Expanded(child: Text(item.key.label)),
                    Text(
                      '$symbol${item.value.round()}',
                      style: text.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(99),
                  child: LinearProgressIndicator(
                    value: total == 0 ? 0 : item.value / total,
                    minHeight: 4,
                    backgroundColor: KoshTokens.lift,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class InsightTips extends StatelessWidget {
  const InsightTips({super.key});

  @override
  Widget build(BuildContext context) {
    return Text(
      'Green room means the month is still inside budget. Bars show which category is eating the ledger.',
      style: Theme.of(
        context,
      ).textTheme.bodySmall?.copyWith(color: KoshTokens.textMuted),
    );
  }
}
