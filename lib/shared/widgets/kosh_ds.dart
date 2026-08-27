import 'package:flutter/material.dart';

import '../../core/theme/kosh_tokens.dart';
import '../../models/money_entry.dart';
import '../../widgets/kosh_chrome.dart';

class KoshCard extends StatelessWidget {
  const KoshCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(KoshTokens.space16),
    this.color,
    this.onTap,
    this.semanticLabel,
  });

  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final card = KoshSurface(
      padding: padding,
      color: color,
      onTap: onTap,
      child: child,
    );
    if (semanticLabel == null) return card;
    return Semantics(label: semanticLabel, child: card);
  }
}

class KoshButton extends StatelessWidget {
  const KoshButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.tonal = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool tonal;

  @override
  Widget build(BuildContext context) {
    if (tonal) {
      return icon == null
          ? FilledButton.tonal(onPressed: onPressed, child: Text(label))
          : FilledButton.tonalIcon(
              onPressed: onPressed,
              icon: Icon(icon, size: KoshTokens.iconMd),
              label: Text(label),
            );
    }
    return icon == null
        ? FilledButton(onPressed: onPressed, child: Text(label))
        : FilledButton.icon(
            onPressed: onPressed,
            icon: Icon(icon, size: KoshTokens.iconMd),
            label: Text(label),
          );
  }
}

class KoshAmount extends StatelessWidget {
  const KoshAmount({
    super.key,
    required this.symbol,
    required this.value,
    this.style,
    this.animate = true,
  });

  final String symbol;
  final double value;
  final TextStyle? style;
  final bool animate;

  @override
  Widget build(BuildContext context) {
    if (!animate) {
      return MoneyText(symbol: symbol, value: value, style: style);
    }
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: value),
      duration: KoshTokens.motion,
      curve: KoshTokens.curve,
      builder: (context, animated, _) {
        return MoneyText(symbol: symbol, value: animated, style: style);
      },
    );
  }
}

class KoshMetric extends StatelessWidget {
  const KoshMetric({
    super.key,
    required this.label,
    required this.child,
    this.caption,
  });

  final String label;
  final Widget child;
  final String? caption;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: KoshTokens.space4),
        child,
        if (caption != null)
          Text(caption!, style: Theme.of(context).textTheme.bodySmall),
      ],
    );
  }
}

class KoshSectionHeader extends StatelessWidget {
  const KoshSectionHeader({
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
    return SectionHeader(title: title, caption: caption, trailing: trailing);
  }
}

class KoshEmptyState extends StatelessWidget {
  const KoshEmptyState({
    super.key,
    required this.title,
    this.action,
    this.icon = Icons.inbox_outlined,
  });

  final String title;
  final Widget? action;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return KoshCard(
      child: Column(
        children: [
          Icon(icon, size: 42),
          const SizedBox(height: 10),
          Text(title, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 14), action!],
        ],
      ),
    );
  }
}

class KoshLoadingState extends StatelessWidget {
  const KoshLoadingState({super.key, this.label = 'Working…'});

  final String label;

  @override
  Widget build(BuildContext context) {
    return KoshCard(
      child: Row(
        children: [
          const SizedBox(
            width: 22,
            height: 22,
            child: CircularProgressIndicator(strokeWidth: 2.4),
          ),
          const SizedBox(width: 12),
          Text(label),
        ],
      ),
    );
  }
}

class KoshInsightCard extends StatelessWidget {
  const KoshInsightCard({
    super.key,
    required this.title,
    required this.body,
    this.generated = false,
  });

  final String title;
  final String body;
  final bool generated;

  @override
  Widget build(BuildContext context) {
    return KoshCard(
      color: Theme.of(
        context,
      ).colorScheme.secondaryContainer.withValues(alpha: 0.35),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
              if (generated)
                const Chip(
                  visualDensity: VisualDensity.compact,
                  label: Text('AI copy'),
                ),
            ],
          ),
          const SizedBox(height: 8),
          Text(body),
        ],
      ),
    );
  }
}

class KoshTransactionTile extends StatelessWidget {
  const KoshTransactionTile({
    super.key,
    required this.entry,
    required this.symbol,
    required this.onTap,
    required this.onDelete,
  });

  final MoneyEntry entry;
  final String symbol;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: '${entry.displayName} ${entry.amount.round()}',
      child: Dismissible(
        key: ValueKey(entry.id),
        direction: DismissDirection.endToStart,
        background: DecoratedBox(
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.errorContainer,
            borderRadius: BorderRadius.circular(KoshTokens.r24),
          ),
          child: const Align(
            alignment: Alignment.centerRight,
            child: Padding(
              padding: EdgeInsets.only(right: 18),
              child: Icon(Icons.delete_outline),
            ),
          ),
        ),
        onDismissed: (_) => onDelete(),
        child: Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: KoshCard(
            onTap: onTap,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                CircleAvatar(child: Icon(entry.category.icon, size: 20)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        entry.note.isEmpty ? entry.displayName : entry.note,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                      Text(
                        '${entry.category.label} · ${entry.merchant.isEmpty ? entry.account : entry.merchant}',
                        style: Theme.of(context).textTheme.bodySmall,
                      ),
                    ],
                  ),
                ),
                Text(
                  '${entry.isIncome ? '+' : '-'}$symbol${entry.amount.round()}',
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: entry.isIncome
                        ? Theme.of(context).colorScheme.secondary
                        : Theme.of(context).colorScheme.error,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
