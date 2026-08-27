import '../models/money_entry.dart';
import '../models/spend_category.dart';

class DemoWorld {
  const DemoWorld._();

  static List<MoneyEntry> transactions({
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

    MoneyEntry tx({
      required double amount,
      required EntryKind kind,
      required SpendCategory category,
      required String note,
      required DateTime at,
      String merchant = '',
      bool recurring = false,
      List<String> tags = const [],
    }) {
      return MoneyEntry(
        id: nextId(),
        amount: amount,
        kind: kind,
        category: category,
        note: note,
        happenedAt: at,
        merchant: merchant,
        recurring: recurring,
        tags: tags,
        createdAt: at,
        updatedAt: at,
      );
    }

    return [
      tx(
        amount: 60000,
        kind: EntryKind.income,
        category: SpendCategory.salary,
        merchant: 'Employer',
        at: day(18, 9),
        note: 'August salary',
        tags: const ['payroll'],
      ),
      tx(
        amount: 8000,
        kind: EntryKind.income,
        category: SpendCategory.freelance,
        merchant: 'Studio retainer',
        at: day(9, 16),
        note: 'Weekend UI gig',
      ),
      tx(
        amount: 15000,
        kind: EntryKind.spend,
        category: SpendCategory.bills,
        merchant: 'Rent',
        at: day(16, 10),
        note: 'Home share',
        recurring: true,
        tags: const ['housing'],
      ),
      tx(
        amount: 199,
        kind: EntryKind.spend,
        category: SpendCategory.fun,
        merchant: 'StreamPass',
        at: day(12, 8),
        note: 'Subscription',
        recurring: true,
      ),
      tx(
        amount: 999,
        kind: EntryKind.spend,
        category: SpendCategory.health,
        merchant: 'Iron Gym',
        at: day(11, 7),
        note: 'Membership',
        recurring: true,
      ),
      tx(
        amount: 840,
        kind: EntryKind.spend,
        category: SpendCategory.food,
        merchant: 'MTR',
        at: day(1, 13),
        note: 'Dosa and filter coffee',
      ),
      tx(
        amount: 60,
        kind: EntryKind.spend,
        category: SpendCategory.travel,
        merchant: 'Namma Metro',
        at: day(1, 9),
        note: 'Namma Metro',
      ),
      tx(
        amount: 2199,
        kind: EntryKind.spend,
        category: SpendCategory.shopping,
        merchant: 'AudioHouse',
        at: day(4, 19),
        note: 'Earphones',
      ),
      tx(
        amount: 350,
        kind: EntryKind.spend,
        category: SpendCategory.health,
        merchant: 'Well Pharmacy',
        at: day(6, 18),
        note: 'Pharmacy',
      ),
      tx(
        amount: 499,
        kind: EntryKind.spend,
        category: SpendCategory.fun,
        merchant: 'PVR',
        at: day(3, 20),
        note: 'Movie night',
      ),
      tx(
        amount: 180,
        kind: EntryKind.spend,
        category: SpendCategory.food,
        merchant: 'Office canteen',
        at: day(0, 14),
        note: 'Office lunch',
      ),
    ];
  }

  static List<RecurringRule> recurring(DateTime now) {
    DateTime due(int day) => DateTime(now.year, now.month, day.clamp(1, 28));
    return [
      RecurringRule(
        id: 'r1',
        merchant: 'Rent',
        amount: 15000,
        interval: Recurrence.monthly,
        nextDue: due(5),
        category: SpendCategory.bills,
      ),
      RecurringRule(
        id: 'r2',
        merchant: 'StreamPass',
        amount: 199,
        interval: Recurrence.monthly,
        nextDue: due(12),
        category: SpendCategory.fun,
      ),
      RecurringRule(
        id: 'r3',
        merchant: 'Iron Gym',
        amount: 999,
        interval: Recurrence.monthly,
        nextDue: due(8),
        category: SpendCategory.health,
      ),
    ];
  }

  static List<MoneyGoal> goals(DateTime now) {
    return [
      MoneyGoal(
        id: 'g1',
        name: 'Emergency fund',
        targetAmount: 120000,
        currentAmount: 38000,
        targetDate: DateTime(now.year, now.month + 8),
        monthlyContribution: 10000,
      ),
      MoneyGoal(
        id: 'g2',
        name: 'Laptop',
        targetAmount: 85000,
        currentAmount: 22000,
        targetDate: DateTime(now.year, now.month + 5),
        monthlyContribution: 12000,
      ),
    ];
  }
}
