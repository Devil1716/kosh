import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/money_entry.dart';
import '../models/spend_category.dart';
import '../state/wallet_store.dart';
import '../widgets/category_picker.dart';
import '../widgets/kosh_chrome.dart';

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
  final _merchant = TextEditingController();
  final _form = GlobalKey<FormState>();
  late bool _recurring;
  late PaymentMethod _method;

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
      _merchant.text = existing.merchant;
    }
    _recurring = existing?.recurring ?? false;
    _method = existing?.paymentMethod ?? PaymentMethod.upi;
  }

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    _merchant.dispose();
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
        merchant: _merchant.text,
        recurring: _recurring,
        paymentMethod: _method,
      );
    } else {
      await store.replace(
        widget.existing!.copyWith(
          amount: amount,
          kind: _kind,
          category: _category,
          note: _note.text,
          happenedAt: _when,
          merchant: _merchant.text,
          recurring: _recurring,
          paymentMethod: _method,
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
      appBar: AppBar(
        title: Text(editing ? 'Edit entry' : 'New entry'),
        actions: [
          IconButton(
            tooltip: 'Save',
            onPressed: _save,
            icon: const Icon(Icons.check),
          ),
        ],
      ),
      body: Form(
        key: _form,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            KoshSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Type', style: Theme.of(context).textTheme.titleMedium),
                  const SizedBox(height: 10),
                  SegmentedButton<EntryKind>(
                    segments: const [
                      ButtonSegment(
                        value: EntryKind.spend,
                        label: Text('Spend'),
                        icon: Icon(Icons.south_west),
                      ),
                      ButtonSegment(
                        value: EntryKind.income,
                        label: Text('Income'),
                        icon: Icon(Icons.north_east),
                      ),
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
                ],
              ),
            ),
            const SizedBox(height: 12),
            KoshSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Amount',
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                  const SizedBox(height: 10),
                  TextFormField(
                    controller: _amount,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.]')),
                    ],
                    decoration: InputDecoration(
                      prefixText: '${WalletScope.of(context).currencySymbol} ',
                      labelText: 'How much',
                    ),
                    validator: (value) {
                      final parsed = double.tryParse(value?.trim() ?? '');
                      if (parsed == null || parsed <= 0) {
                        return 'Enter an amount greater than zero';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  AmountChips(
                    onPick: (value) => setState(() => _amount.text = '$value'),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            KoshSurface(
              child: Column(
                children: [
                  TextFormField(
                    controller: _note,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      labelText: 'Note',
                      hintText: 'Lunch, metro card, rent…',
                      prefixIcon: Icon(Icons.notes_outlined),
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _merchant,
                    textCapitalization: TextCapitalization.words,
                    decoration: const InputDecoration(
                      labelText: 'Merchant',
                      prefixIcon: Icon(Icons.storefront_outlined),
                    ),
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Recurring'),
                    value: _recurring,
                    onChanged: (value) => setState(() => _recurring = value),
                  ),
                  Wrap(
                    spacing: 8,
                    children: PaymentMethod.values.map((method) {
                      return ChoiceChip(
                        label: Text(method.name),
                        selected: _method == method,
                        onSelected: (_) => setState(() => _method = method),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 8),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const CircleAvatar(
                      child: Icon(Icons.calendar_month),
                    ),
                    title: const Text('Date'),
                    subtitle: Text('${_when.day}/${_when.month}/${_when.year}'),
                    trailing: const Icon(Icons.edit_calendar_outlined),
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
                ],
              ),
            ),
            const SizedBox(height: 12),
            KoshSurface(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionHeader(
                    title: 'Category',
                    caption: 'Pick a bucket',
                  ),
                  const SizedBox(height: 10),
                  CategoryPicker(
                    kind: _kind,
                    selected: _category,
                    onChanged: (value) => setState(() => _category = value),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _save,
              icon: const Icon(Icons.save_outlined),
              label: Text(editing ? 'Save changes' : 'Add to ledger'),
            ),
          ],
        ),
      ),
    );
  }
}
