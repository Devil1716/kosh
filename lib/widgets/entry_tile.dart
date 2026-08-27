import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../core/theme/kosh_tokens.dart';
import '../models/money_entry.dart';

class EntryTile extends StatelessWidget {
  const EntryTile({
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
    final scheme = Theme.of(context).colorScheme;
    final amount =
        '${entry.isIncome ? '+' : '-'}$symbol${entry.amount.toStringAsFixed(0)}';
    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      background: ColoredBox(
        color: scheme.error.withValues(alpha: 0.16),
        child: const Align(
          alignment: Alignment.centerRight,
          child: Padding(
            padding: EdgeInsets.only(right: 18),
            child: Icon(Icons.delete_outline),
          ),
        ),
      ),
      onDismissed: (_) => onDelete(),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
        leading: CircleAvatar(
          radius: 18,
          backgroundColor: entry.isIncome
              ? KoshTokens.success.withValues(alpha: 0.16)
              : scheme.surface,
          child: Icon(entry.category.icon, size: 18, color: scheme.onSurface),
        ),
        title: Text(
          entry.note.isEmpty ? entry.category.label : entry.note,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          '${entry.category.label}  ·  ${DateFormat.MMMd().format(entry.happenedAt)}',
        ),
        trailing: Text(
          amount,
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: entry.isIncome ? KoshTokens.success : scheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class EmptyLedger extends StatelessWidget {
  const EmptyLedger({super.key, required this.searching, required this.onDemo});

  final bool searching;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 32),
      child: Column(
        children: [
          Icon(
            searching ? Icons.search_off : Icons.inbox_outlined,
            size: 36,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          const SizedBox(height: 10),
          Text(
            searching
                ? 'Nothing matches that search.'
                : 'No entries yet. Tap Add to record one.',
            textAlign: TextAlign.center,
          ),
          if (!searching) ...[
            const SizedBox(height: 14),
            TextButton(onPressed: onDemo, child: const Text('Load demo month')),
          ],
        ],
      ),
    );
  }
}
