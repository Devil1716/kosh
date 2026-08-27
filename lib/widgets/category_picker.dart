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
          ChoiceChip(
            avatar: Icon(item.icon, size: 16),
            label: Text(item.label),
            selected: selected == item,
            onSelected: (_) => onChanged(item),
          ),
      ],
    );
  }
}
