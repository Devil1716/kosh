import 'package:flutter_test/flutter_test.dart';

import 'package:kosh/core/ai/ai_provider.dart';
import 'package:kosh/core/analytics/finance_engine.dart';
import 'package:kosh/models/money_entry.dart';
import 'package:kosh/models/spend_category.dart';

void main() {
  const engine = FinanceEngine();

  test('category totals and recurring monthly amount', () {
    final month = DateTime(2026, 8, 1);
    final entries = [
      MoneyEntry(
        id: '1',
        amount: 60000,
        kind: EntryKind.income,
        category: SpendCategory.salary,
        note: 'Salary',
        happenedAt: DateTime(2026, 8, 2),
      ),
      MoneyEntry(
        id: '2',
        amount: 15000,
        kind: EntryKind.spend,
        category: SpendCategory.bills,
        note: 'Rent',
        happenedAt: DateTime(2026, 8, 3),
      ),
      MoneyEntry(
        id: '3',
        amount: 500,
        kind: EntryKind.spend,
        category: SpendCategory.food,
        note: 'Lunch',
        happenedAt: DateTime(2026, 8, 4),
      ),
    ];
    final rules = [
      RecurringRule(
        id: 'r',
        merchant: 'Rent',
        amount: 15000,
        interval: Recurrence.monthly,
        nextDue: DateTime(2026, 8, 5),
        category: SpendCategory.bills,
      ),
    ];
    final snap = engine.analyze(
      entries: entries,
      recurring: rules,
      goals: const [],
      month: month,
      budget: 25000,
      now: DateTime(2026, 8, 10),
    );
    expect(snap.monthIncome, 60000);
    expect(snap.monthSpend, 15500);
    expect(snap.recurringMonthly, 15000);
    expect(snap.spendByCategory[SpendCategory.bills], 15000);
    expect(snap.health.score, inInclusiveRange(0, 100));
  });

  test('forecast remaining is income minus recurring minus typical spend', () {
    final now = DateTime(2026, 8, 27);
    final entries = [
      MoneyEntry(
        id: 'i',
        amount: 30000,
        kind: EntryKind.income,
        category: SpendCategory.salary,
        note: 'Pay',
        happenedAt: now.subtract(const Duration(days: 2)),
      ),
      MoneyEntry(
        id: 's',
        amount: 10000,
        kind: EntryKind.spend,
        category: SpendCategory.food,
        note: 'Food',
        happenedAt: now.subtract(const Duration(days: 1)),
      ),
    ];
    final rules = [
      RecurringRule(
        id: 'r',
        merchant: 'Gym',
        amount: 1000,
        interval: Recurrence.monthly,
        nextDue: now,
        category: SpendCategory.health,
      ),
    ];
    final window = engine.forecast(entries, rules, 30, now);
    expect(window.expectedIncome, 30000);
    expect(window.recurring, 1000);
    expect(window.typicalSpend, 9000);
    expect(window.projectedRemaining, 20000);
  });

  test('goal contribution requirement uses remaining months', () {
    final goal = MoneyGoal(
      id: 'g',
      name: 'Laptop',
      targetAmount: 10000,
      currentAmount: 4000,
      targetDate: DateTime(2026, 11, 1),
      monthlyContribution: 1000,
    );
    expect(engine.requiredMonthlyForGoal(goal, DateTime(2026, 8, 1)), 2000);
    expect(engine.goalOnTrack(goal, DateTime(2026, 8, 1)), isFalse);
  });

  test('local explainer cites ledger numbers', () async {
    const ai = LocalExplainProvider();
    final answer = await ai.explain('Why did I spend more this month?', {
      'monthSpend': 15500,
      'monthIncome': 60000,
      'recurringMonthly': 15000,
      'topCategory': 'Bills',
      'forecast30Remaining': 12000,
    });
    expect(answer.fromModel, isTrue);
    expect(answer.body, contains('15500'));
    expect(answer.body, contains('Bills'));
  });
}
