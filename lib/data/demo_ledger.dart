import '../models/money_entry.dart';
import '../models/spend_category.dart';

class DemoLedger {
  const DemoLedger._();

  static List<MoneyEntry> month({
    required DateTime now,
    required String Function() nextId,
  }) {
    DateTime day(int offset, [int hour = 12]) {
      return DateTime(
        now.year,
        now.month,
        now.day,
      ).subtract(Duration(days: offset)).add(Duration(hours: hour));
    }

    return [
      MoneyEntry(
        id: nextId(),
        amount: 42000,
        kind: EntryKind.income,
        category: SpendCategory.salary,
        note: 'August salary',
        happenedAt: day(18, 9),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 4500,
        kind: EntryKind.income,
        category: SpendCategory.freelance,
        note: 'Weekend UI gig',
        happenedAt: day(9, 16),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 12500,
        kind: EntryKind.spend,
        category: SpendCategory.bills,
        note: 'Rent share',
        happenedAt: day(16, 10),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 840,
        kind: EntryKind.spend,
        category: SpendCategory.food,
        note: 'Dosa and filter coffee',
        happenedAt: day(1, 13),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 60,
        kind: EntryKind.spend,
        category: SpendCategory.travel,
        note: 'Namma Metro',
        happenedAt: day(1, 9),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 2199,
        kind: EntryKind.spend,
        category: SpendCategory.shopping,
        note: 'Earphones',
        happenedAt: day(4, 19),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 350,
        kind: EntryKind.spend,
        category: SpendCategory.health,
        note: 'Pharmacy',
        happenedAt: day(6, 18),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 499,
        kind: EntryKind.spend,
        category: SpendCategory.fun,
        note: 'Movie night',
        happenedAt: day(3, 20),
      ),
      MoneyEntry(
        id: nextId(),
        amount: 180,
        kind: EntryKind.spend,
        category: SpendCategory.food,
        note: 'Office lunch',
        happenedAt: day(0, 14),
      ),
    ];
  }
}
