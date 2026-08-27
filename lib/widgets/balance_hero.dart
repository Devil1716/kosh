import 'dart:math' as math;

import 'package:flutter/material.dart';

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
    return KoshSurface(
      color: scheme.primaryContainer,
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('This month', style: Theme.of(context).textTheme.labelLarge),
              const Spacer(),
              Chip(
                visualDensity: VisualDensity.compact,
                avatar: Icon(
                  net >= 0 ? Icons.trending_up : Icons.trending_down,
                  size: 16,
                ),
                label: Text(net >= 0 ? 'In surplus' : 'In deficit'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          MoneyText(
            symbol: symbol,
            value: net,
            style: Theme.of(context).textTheme.displaySmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  letterSpacing: -1,
                ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            height: 46,
            child: CustomPaint(
              painter: SparklinePainter(
                values: dailySpend,
                color: scheme.primary,
              ),
              child: const SizedBox.expand(),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: _pill(context, 'In', income, Icons.south_west, scheme.tertiaryContainer)),
              const SizedBox(width: 8),
              Expanded(child: _pill(context, 'Out', spend, Icons.north_east, scheme.errorContainer)),
              const SizedBox(width: 8),
              Expanded(child: _pill(context, 'All', allTime, Icons.all_inclusive, scheme.secondaryContainer)),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Text('Budget', style: Theme.of(context).textTheme.labelLarge),
              const Spacer(),
              MoneyText(symbol: symbol, value: budget),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: budgetUsed.clamp(0, 1),
              minHeight: 10,
              color: budgetUsed > 1 ? scheme.error : scheme.primary,
              backgroundColor: scheme.surface.withValues(alpha: 0.45),
            ),
          ),
        ],
      ),
    );
  }

  Widget _pill(
    BuildContext context,
    String label,
    double value,
    IconData icon,
    Color color,
  ) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 14),
                const SizedBox(width: 4),
                Text(label, style: Theme.of(context).textTheme.labelSmall),
              ],
            ),
            const SizedBox(height: 4),
            MoneyText(
              symbol: symbol,
              value: value,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
          ],
        ),
      ),
    );
  }
}

class SparklinePainter extends CustomPainter {
  SparklinePainter({required this.values, required this.color});

  final List<double> values;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    if (values.isEmpty) {
      return;
    }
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
      ..strokeWidth = 2.4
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
      ('Entries', '$count', Icons.receipt_long_outlined),
      ('Avg out', '$symbol${avgSpend.round()}', Icons.speed),
      ('Top cat', topCategory, Icons.category_outlined),
      ('Left', '$symbol${budgetLeft.round()}', Icons.savings_outlined),
    ];
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 10,
      crossAxisSpacing: 10,
      childAspectRatio: 1.7,
      children: [
        for (final tile in tiles)
          KoshSurface(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(tile.$3, size: 18),
                const Spacer(),
                Text(tile.$1, style: Theme.of(context).textTheme.labelMedium),
                Text(tile.$2, style: Theme.of(context).textTheme.titleMedium),
              ],
            ),
          ),
      ],
    );
  }
}
