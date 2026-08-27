import 'package:flutter_test/flutter_test.dart';

import 'package:kosh/models/money_entry.dart';
import 'package:kosh/models/spend_category.dart';

void main() {
  test('money entry survives json roundtrip', () {
    final original = MoneyEntry(
      id: 'abc',
      amount: 240,
      kind: EntryKind.spend,
      category: SpendCategory.food,
      note: 'Dosa',
      happenedAt: DateTime.utc(2026, 8, 27, 10),
    );

    final copy = MoneyEntry.fromJson(original.toJson());

    expect(copy.id, original.id);
    expect(copy.amount, original.amount);
    expect(copy.kind, EntryKind.spend);
    expect(copy.category, SpendCategory.food);
    expect(copy.note, 'Dosa');
    expect(copy.isIncome, isFalse);
  });

  test('salary is treated as income', () {
    expect(SpendCategory.salary.isIncome, isTrue);
    expect(SpendCategory.food.isIncome, isFalse);
  });
}
