import 'package:flutter/material.dart';

import '../models/money_entry.dart';
import '../models/spend_category.dart';

class CategoryPicker extends StatelessWidget {
  const CategoryPicker({
    super.key,
    required this.kind,
    required this.selected,
    required this.onChanged,
  });

  final EntryKind kind;
  final SpendCategory selected;
  final ValueChanged<SpendCategory> onChanged;

  @override
  Widget build(BuildContext context) {
    final options = SpendCategory.values.where((item) {
      return kind == EntryKind.income ? item.isIncome : !item.isIncome;
    });
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final item in options)
          FilterChip(
            showCheckmark: false,
            avatar: Icon(item.icon, size: 16),
            label: Text(item.label),
            selected: selected == item,
            onSelected: (_) => onChanged(item),
          ),
      ],
    );
  }
}

class AmountChips extends StatelessWidget {
  const AmountChips({super.key, required this.onPick});

  final ValueChanged<int> onPick;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        for (final value in [50, 100, 200, 500, 1000, 2500])
          ActionChip(
            avatar: const Icon(Icons.bolt, size: 16),
            label: Text('$value'),
            onPressed: () => onPick(value),
          ),
      ],
    );
  }
}

class SettingsSection extends StatelessWidget {
  const SettingsSection({
    super.key,
    required this.icon,
    required this.title,
    required this.child,
  });

  final IconData icon;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ListTile(
              leading: CircleAvatar(child: Icon(icon)),
              title: Text(
                title,
                style: const TextStyle(fontWeight: FontWeight.w800),
              ),
            ),
            child,
          ],
        ),
      ),
    );
  }
}
