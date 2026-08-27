import 'package:flutter/material.dart';

import '../models/spend_category.dart';
import 'kosh_chrome.dart';
import 'month_chart.dart';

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
    return KoshSurface(
      color: ok
          ? Theme.of(context).colorScheme.tertiaryContainer
          : Theme.of(context).colorScheme.errorContainer,
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(ok ? 'Budget room' : 'Over budget'),
                Text(
                  '$symbol${leftover.abs().round()} ${ok ? 'left' : 'over'}',
                  style: Theme.of(context).textTheme.headlineSmall,
                ),
                Text('Spent $symbol${spent.round()} of $symbol${budget.round()}'),
              ],
            ),
          ),
          SizedBox(
            width: 72,
            height: 72,
            child: Stack(
              fit: StackFit.expand,
              children: [
                CircularProgressIndicator(
                  value: budget <= 0 ? 0 : (spent / budget).clamp(0, 1),
                  strokeWidth: 8,
                ),
                Center(child: Icon(ok ? Icons.verified : Icons.warning_amber)),
              ],
            ),
          ),
        ],
      ),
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
    return KoshSurface(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(
            title: 'Spend split',
            caption: 'Donut + ranked bars',
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 210,
            child: MonthChart(
              slices: slices,
              holeColor: Theme.of(context).colorScheme.surface,
            ),
          ),
          const Divider(height: 28),
          for (final item in slices.entries)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(item.key.icon, size: 18),
                      const SizedBox(width: 8),
                      Expanded(child: Text(item.key.label)),
                      Text(
                        '$symbol${item.value.round()} · ${total == 0 ? 0 : (item.value / total * 100).round()}%',
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(99),
                    child: LinearProgressIndicator(
                      value: total == 0 ? 0 : item.value / total,
                      minHeight: 8,
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

class InsightTips extends StatelessWidget {
  const InsightTips({super.key});

  @override
  Widget build(BuildContext context) {
    return const ExpansionTile(
      leading: Icon(Icons.lightbulb_outline),
      title: Text('How to read this'),
      children: [
        ListTile(
          dense: true,
          title: Text('Green room means the month is still inside budget.'),
        ),
        ListTile(
          dense: true,
          title: Text('Bars show which category is eating the ledger.'),
        ),
      ],
    );
  }
}
