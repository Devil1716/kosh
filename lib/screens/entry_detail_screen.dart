import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../models/money_entry.dart';
import '../state/wallet_store.dart';
import '../shared/widgets/kosh_ds.dart';
import 'add_entry_screen.dart';

class EntryDetailScreen extends StatelessWidget {
  const EntryDetailScreen({super.key, required this.entry});

  final MoneyEntry entry;

  @override
  Widget build(BuildContext context) {
    final store = WalletScope.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(entry.displayName),
        actions: [
          IconButton(
            tooltip: 'Duplicate',
            onPressed: () async {
              await store.duplicate(entry);
              if (context.mounted) Navigator.pop(context);
            },
            icon: const Icon(Icons.copy_outlined),
          ),
          IconButton(
            tooltip: 'Edit',
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => AddEntryScreen(existing: entry),
                ),
              );
            },
            icon: const Icon(Icons.edit_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          KoshCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${entry.isIncome ? '+' : '-'}${store.currencySymbol}${entry.amount.round()}',
                  style: Theme.of(context).textTheme.displaySmall,
                ),
                const SizedBox(height: 8),
                Text(entry.note.isEmpty ? 'No note' : entry.note),
              ],
            ),
          ),
          const SizedBox(height: 12),
          KoshCard(
            child: Column(
              children: [
                _row('Merchant', entry.merchant.isEmpty ? '—' : entry.merchant),
                _row('Category', entry.category.label),
                _row('Account', entry.account),
                _row('Method', entry.paymentMethod.name),
                _row(
                  'When',
                  DateFormat.yMMMd().add_jm().format(entry.happenedAt),
                ),
                _row('Recurring', entry.recurring ? 'Yes' : 'No'),
                _row('Tags', entry.tags.isEmpty ? '—' : entry.tags.join(', ')),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _row(String label, String value) {
    return ListTile(
      contentPadding: EdgeInsets.zero,
      title: Text(label),
      trailing: Text(value),
    );
  }
}
