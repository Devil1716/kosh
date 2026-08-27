import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/money_entry.dart';
import '../models/spend_category.dart';
import '../state/wallet_store.dart';
import '../widgets/category_picker.dart';

class AddEntryScreen extends StatefulWidget {
  const AddEntryScreen({super.key, this.existing});

  final MoneyEntry? existing;

  @override
  State<AddEntryScreen> createState() => _AddEntryScreenState();
}

class _AddEntryScreenState extends State<AddEntryScreen> {
  late EntryKind _kind;
  late SpendCategory _category;
  late DateTime _when;
  final _amount = TextEditingController();
  final _note = TextEditingController();
  final _form = GlobalKey<FormState>();

  @override
  void initState() {
    super.initState();
    final existing = widget.existing;
    _kind = existing?.kind ?? EntryKind.spend;
    _category = existing?.category ?? SpendCategory.food;
    _when = existing?.happenedAt ?? DateTime.now();
    if (existing != null) {
      _amount.text = existing.amount.toStringAsFixed(0);
      _note.text = existing.note;
    }
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_form.currentState!.validate()) {
      return;
    }
    final store = WalletScope.of(context);
    final amount = double.parse(_amount.text.trim());
    if (widget.existing == null) {
      await store.addEntry(
        amount: amount,
        kind: _kind,
        category: _category,
        note: _note.text,
        happenedAt: _when,
      );
    } else {
      await store.replace(
        widget.existing!.copyWith(
          amount: amount,
          kind: _kind,
          category: _category,
          note: _note.text,
          happenedAt: _when,
        ),
      );
    }
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final editing = widget.existing != null;
    return Scaffold(
      appBar: AppBar(title: Text(editing ? 'Edit entry' : 'New entry')),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(20),
          children: [
            SegmentedButton<EntryKind>(
              segments: const [
                ButtonSegment(value: EntryKind.spend, label: Text('Spend'), icon: Icon(Icons.south_west)),
                ButtonSegment(value: EntryKind.income, label: Text('Income'), icon: Icon(Icons.north_east)),
              ],
              selected: {_kind},
              onSelectionChanged: (value) {
                setState(() {
                  _kind = value.first;
                  _category = _kind == EntryKind.income
                      ? SpendCategory.salary
                      : SpendCategory.food;
                });
              },
            ),
            const SizedBox(height: 20),
            TextFormField(
              controller: _amount,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
              ],
              decoration: const InputDecoration(
                labelText: 'Amount',
                border: OutlineInputBorder(),
              ),
              validator: (value) {
                final parsed = double.tryParse(value?.trim() ?? '');
                if (parsed == null || parsed <= 0) {
                  return 'Enter an amount greater than zero';
                }
                return null;
              },
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [50, 100, 200, 500, 1000].map((value) {
                return ActionChip(
                  label: Text('$value'),
                  onPressed: () => setState(() => _amount.text = '$value'),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            TextFormField(
              controller: _note,
              textCapitalization: TextCapitalization.sentences,
              decoration: const InputDecoration(
                labelText: 'Note',
                hintText: 'Lunch, metro card, rent…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            ListTile(
              contentPadding: EdgeInsets.zero,
              title: const Text('Date'),
              subtitle: Text(
                '${_when.day}/${_when.month}/${_when.year}',
              ),
              trailing: const Icon(Icons.calendar_month),
              onTap: () async {
                final picked = await showDatePicker(
                  context: context,
                  initialDate: _when,
                  firstDate: DateTime(2020),
                  lastDate: DateTime.now().add(const Duration(days: 1)),
                );
                if (picked != null) {
                  setState(() => _when = picked);
                }
              },
            ),
            const SizedBox(height: 8),
            Text('Category', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 8),
            CategoryPicker(
              kind: _kind,
              selected: _category,
              onChanged: (value) => setState(() => _category = value),
            ),
            const SizedBox(height: 28),
            FilledButton(
              onPressed: _save,
              child: Text(editing ? 'Save changes' : 'Add to ledger'),
            ),
          ],
        ),
      ),
    );
  }
}
