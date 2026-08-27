import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../models/spend_category.dart';

class MonthChart extends StatelessWidget {
  const MonthChart({
    super.key,
    required this.slices,
    required this.holeColor,
  });

  final Map<SpendCategory, double> slices;
  final Color holeColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _PiePainter(
        slices: slices,
        holeColor: holeColor,
        colors: [
          Theme.of(context).colorScheme.primary,
          Theme.of(context).colorScheme.tertiary,
          Theme.of(context).colorScheme.secondary,
          const Color(0xFFB23A48),
          const Color(0xFF1F6F54),
          const Color(0xFFD4A373),
          const Color(0xFF457B9D),
        ],
      ),
    );
  }
}

class _PiePainter extends CustomPainter {
  _PiePainter({
    required this.slices,
    required this.colors,
    required this.holeColor,
  });

  final Map<SpendCategory, double> slices;
  final List<Color> colors;
  final Color holeColor;

  @override
  void paint(Canvas canvas, Size size) {
    final total = slices.values.fold(0.0, (sum, value) => sum + value);
    if (total <= 0) {
      return;
    }
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);
    var start = -math.pi / 2;
    var index = 0;
    for (final value in slices.values) {
      final sweep = (value / total) * math.pi * 2;
      final paint = Paint()
        ..style = PaintingStyle.fill
        ..color = colors[index % colors.length];
      canvas.drawArc(rect, start, sweep, true, paint);
      start += sweep;
      index += 1;
    }
    canvas.drawCircle(center, radius * 0.55, Paint()..color = holeColor);
  }

  @override
  bool shouldRepaint(covariant _PiePainter oldDelegate) {
    return oldDelegate.slices != slices || oldDelegate.holeColor != holeColor;
  }
}
