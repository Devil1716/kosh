import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../core/theme/kosh_tokens.dart';
import 'kosh_chrome.dart';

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
    required this.dailySpend,
  });

  final String symbol;
  final double net;
  final double income;
  final double spend;
  final double allTime;
  final double budget;
  final double budgetUsed;
  final List<double> dailySpend;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  'THIS MONTH',
                  style: Theme.of(context).textTheme.labelLarge,
                ),
                const Spacer(),
                Text(
                  net >= 0 ? 'Surplus' : 'Deficit',
                  style: TextStyle(
                    color: net >= 0 ? KoshTokens.success : KoshTokens.danger,
                    fontWeight: FontWeight.w600,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            MoneyText(
              symbol: symbol,
              value: net,
              style: Theme.of(context).textTheme.displaySmall,
            ),
            const SizedBox(height: 16),
            SizedBox(
              height: 36,
              child: CustomPaint(
                painter: SparklinePainter(
                  values: dailySpend,
                  color: scheme.primary,
                ),
                child: const SizedBox.expand(),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: _metric(context, 'In', income, KoshTokens.success),
                ),
                Expanded(
                  child: _metric(context, 'Out', spend, KoshTokens.danger),
                ),
                Expanded(
                  child: _metric(context, 'Budget', budget, scheme.onSurface),
                ),
              ],
            ),
            const SizedBox(height: 14),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: LinearProgressIndicator(
                value: budgetUsed.clamp(0, 1),
                minHeight: 4,
                color: budgetUsed > 1 ? scheme.error : scheme.primary,
                backgroundColor: scheme.outlineVariant,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    String label,
    double value,
    Color color,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.bodySmall),
        const SizedBox(height: 2),
        MoneyText(
          symbol: symbol,
          value: value,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: color,
            fontSize: 15,
          ),
        ),
      ],
    );
  }
}

class SparklinePainter extends CustomPainter {
  SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) return;
    final max = values.reduce(math.max).clamp(1, double.infinity);
    final path = Path();
    for (var i = 0; i < values.length; i++) {
      final x = size.width * (i / (values.length - 1).clamp(1, 999));
      final y = size.height - (values[i] / max) * size.height;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    final paint = Paint()
      ..color = color
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant SparklinePainter oldDelegate) {
    return oldDelegate.values != values || oldDelegate.color != color;
  }
}

class QuickStatGrid extends StatelessWidget {
  const QuickStatGrid({
    super.key,
    required this.symbol,
    required this.count,
    required this.avgSpend,
    required this.topCategory,
    required this.budgetLeft,
  });

  final String symbol;
  final int count;
  final double avgSpend;
  final String topCategory;
  final double budgetLeft;

  @override
  Widget build(BuildContext context) {
    final tiles = [
      ('Entries', '$count'),
      ('Avg out', '$symbol${avgSpend.round()}'),
      ('Top', topCategory),
      ('Left', '$symbol${budgetLeft.round()}'),
    ];
    return Row(
      children: [
        for (var i = 0; i < tiles.length; i++) ...[
          if (i > 0) const SizedBox(width: 8),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(12, 12, 12, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      tiles[i].$1,
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      tiles[i].$2,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ],
    );
  }
}
