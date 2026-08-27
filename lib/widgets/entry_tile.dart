import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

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
    final amount =
        '${entry.isIncome ? '+' : '-'}$symbol${entry.amount.toStringAsFixed(0)}';
    return Dismissible(
      key: ValueKey(entry.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 16),
        color: Theme.of(context).colorScheme.errorContainer,
        child: const Icon(Icons.delete_outline),
      ),
      onDismissed: (_) => onDelete(),
      child: ListTile(
        onTap: onTap,
        contentPadding: EdgeInsets.zero,
        leading: CircleAvatar(
          child: Icon(entry.category.icon, size: 20),
        ),
        title: Text(entry.note.isEmpty ? entry.category.label : entry.note),
        subtitle: Text(
          '${entry.category.label} · ${DateFormat.MMMd().format(entry.happenedAt)}',
        ),
        trailing: Text(
          amount,
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: entry.isIncome
                ? const Color(0xFF1F6F54)
                : Theme.of(context).colorScheme.error,
          ),
        ),
      ),
    );
  }
}
