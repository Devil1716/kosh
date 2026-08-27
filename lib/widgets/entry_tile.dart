import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/money_entry.dart';
import 'kosh_chrome.dart';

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
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Dismissible(
        key: ValueKey(entry.id),
        direction: DismissDirection.endToStart,
        background: DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.errorContainer,
            borderRadius: BorderRadius.circular(22),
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
        child: KoshSurface(
          onTap: onTap,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            children: [
              Badge(
                isLabelVisible: entry.isIncome,
                label: const Text('IN'),
                child: CircleAvatar(
                  backgroundColor: entry.isIncome
                      ? scheme.tertiaryContainer
                      : scheme.secondaryContainer,
                  child: Icon(entry.category.icon, size: 20),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      entry.note.isEmpty ? entry.category.label : entry.note,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 6,
                      children: [
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(entry.category.label),
                          avatar: Icon(entry.category.icon, size: 14),
                        ),
                        Chip(
                          visualDensity: VisualDensity.compact,
                          label: Text(DateFormat.MMMd().format(entry.happenedAt)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(
                    amount,
                    style: TextStyle(
                      fontWeight: FontWeight.w800,
                      color: entry.isIncome ? const Color(0xFF1F6F54) : scheme.error,
                    ),
                  ),
                  IconButton(
                    tooltip: 'Edit',
                    visualDensity: VisualDensity.compact,
                    onPressed: onTap,
                    icon: const Icon(Icons.chevron_right),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class EmptyLedger extends StatelessWidget {
  const EmptyLedger({
    super.key,
    required this.searching,
    required this.onDemo,
  });

  final bool searching;
  final VoidCallback onDemo;

  @override
  Widget build(BuildContext context) {
    return KoshSurface(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Icon(
            searching ? Icons.search_off : Icons.inbox_outlined,
            size: 42,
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
            FilledButton.tonalIcon(
              onPressed: onDemo,
              icon: const Icon(Icons.auto_awesome),
              label: const Text('Load demo month'),
            ),
          ],
        ],
      ),
    );
  }
}
