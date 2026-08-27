import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

class BalanceHero extends StatelessWidget {
  const BalanceHero({
    super.key,
    required this.symbol,
    required this.net,
    required this.income,
    required this.spend,
    required this.allTime,
    required this.budget,
    required this.budgetUsed,
  });

  final String symbol;
  final double net;
  final double income;
  final double spend;
  final double allTime;
  final double budget;
  final double budgetUsed;

  String _money(double value) {
    final format = NumberFormat.decimalPattern();
    final sign = value < 0 ? '-' : '';
    return '$sign$symbol${format.format(value.abs().round())}';
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: scheme.primaryContainer,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('This month', style: Theme.of(context).textTheme.labelLarge),
          const SizedBox(height: 4),
          Text(
            _money(net),
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _stat('In', _money(income))),
              Expanded(child: _stat('Out', _money(spend))),
              Expanded(child: _stat('All time', _money(allTime))),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            'Budget ${_money(budget)}',
            style: Theme.of(context).textTheme.labelLarge,
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: budgetUsed.clamp(0, 1),
              minHeight: 8,
              color: budgetUsed > 1 ? scheme.error : scheme.primary,
              backgroundColor: scheme.surface.withValues(alpha: 0.5),
            ),
          ),
        ],
      ),
    );
  }

  Widget _stat(String label, String value) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(fontWeight: FontWeight.w600)),
      ],
    );
  }
}
