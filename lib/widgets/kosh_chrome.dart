import 'package:flutter/material.dart';

class KoshSurface extends StatelessWidget {
  const KoshSurface({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final card = DecoratedBox(
      decoration: BoxDecoration(
        color: color ?? scheme.surface,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: scheme.outlineVariant.withValues(alpha: 0.55)),
      ),
      child: Padding(padding: padding, child: child),
    );
    if (onTap == null) {
      return card;
    }
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: card,
      ),
    );
  }
}

class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.title,
    this.caption,
    this.trailing,
  });

  final String title;
  final String? caption;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: Theme.of(context).textTheme.titleLarge),
              if (caption != null)
                Text(caption!, style: Theme.of(context).textTheme.bodySmall),
            ],
          ),
        ),
        if (trailing != null) trailing!,
      ],
    );
  }
}

class KoshBrandMark extends StatelessWidget {
  const KoshBrandMark({super.key, this.compact = false});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Padding(
            padding: EdgeInsets.all(compact ? 6 : 8),
            child: Icon(
              Icons.account_balance_outlined,
              color: scheme.primary,
              size: compact ? 18 : 22,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Kosh', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 20)),
            if (!compact)
              Text('Pocket ledger', style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
      ],
    );
  }
}

class MoneyText extends StatelessWidget {
  const MoneyText({
    super.key,
    required this.symbol,
    required this.value,
    this.style,
    this.signed = false,
  });

  final String symbol;
  final double value;
  final TextStyle? style;
  final bool signed;

  @override
  Widget build(BuildContext context) {
    final sign = signed ? (value < 0 ? '-' : (value > 0 ? '+' : '')) : (value < 0 ? '-' : '');
    return Text(
      '$sign$symbol${value.abs().round()}',
      style: style,
    );
  }
}
