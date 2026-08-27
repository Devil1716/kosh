import 'dart:math' as math;

import '../../models/money_entry.dart';
import '../../models/spend_category.dart';

class ForecastWindow {
  const ForecastWindow({
    required this.days,
    required this.expectedIncome,
    required this.recurring,
    required this.typicalSpend,
    required this.projectedRemaining,
  });

  final int days;
  final double expectedIncome;
  final double recurring;
  final double typicalSpend;
  final double projectedRemaining;
}

class HealthReport {
  const HealthReport({required this.score, required this.reasons});

  final int score;
  final List<String> reasons;
}

class AnalyticsSnapshot {
  const AnalyticsSnapshot({
    required this.monthIncome,
    required this.monthSpend,
    required this.monthNet,
    required this.budget,
    required this.budgetLeft,
    required this.savingsRate,
    required this.recurringMonthly,
    required this.committedShare,
    required this.spendByCategory,
    required this.health,
    required this.forecast30,
    required this.forecast60,
    required this.forecast90,
    required this.topCategory,
    required this.avgSpend,
    required this.entryCount,
    required this.upcomingRecurring,
    required this.goalPressure,
  });

  final double monthIncome;
  final double monthSpend;
  final double monthNet;
  final double budget;
  final double budgetLeft;
  final double savingsRate;
  final double recurringMonthly;
  final double committedShare;
  final Map<SpendCategory, double> spendByCategory;
  final HealthReport health;
  final ForecastWindow forecast30;
  final ForecastWindow forecast60;
  final ForecastWindow forecast90;
  final String topCategory;
  final double avgSpend;
  final int entryCount;
  final List<RecurringRule> upcomingRecurring;
  final double goalPressure;
}

class FinanceEngine {
  const FinanceEngine();

  List<MoneyEntry> inMonth(List<MoneyEntry> entries, DateTime month) {
    return entries
        .where(
          (e) =>
              e.happenedAt.year == month.year &&
              e.happenedAt.month == month.month,
        )
        .toList()
      ..sort((a, b) => b.happenedAt.compareTo(a.happenedAt));
  }

  double incomeOf(List<MoneyEntry> monthEntries) => monthEntries
      .where((e) => e.isIncome)
      .fold(0.0, (sum, e) => sum + e.amount);

  double spendOf(List<MoneyEntry> monthEntries) => monthEntries
      .where((e) => !e.isIncome)
      .fold(0.0, (sum, e) => sum + e.amount);

  Map<SpendCategory, double> spendByCategory(List<MoneyEntry> monthEntries) {
    final map = <SpendCategory, double>{};
    for (final entry in monthEntries.where((e) => !e.isIncome)) {
      map[entry.category] = (map[entry.category] ?? 0) + entry.amount;
    }
    return map;
  }

  double recurringMonthly(List<RecurringRule> rules) {
    return rules
        .where((r) => r.active)
        .fold(0.0, (sum, r) => sum + r.monthlyAmount);
  }

  double requiredMonthlyForGoal(MoneyGoal goal, DateTime now) {
    final months = _monthsUntil(now, goal.targetDate);
    if (months <= 0) return goal.remaining;
    return goal.remaining / months;
  }

  DateTime? projectedGoalDate(MoneyGoal goal) {
    if (goal.monthlyContribution <= 0) return null;
    final months = (goal.remaining / goal.monthlyContribution).ceil();
    return DateTime(DateTime.now().year, DateTime.now().month + months);
  }

  bool goalOnTrack(MoneyGoal goal, DateTime now) {
    final need = requiredMonthlyForGoal(goal, now);
    return goal.monthlyContribution + 0.01 >= need;
  }

  AnalyticsSnapshot analyze({
    required List<MoneyEntry> entries,
    required List<RecurringRule> recurring,
    required List<MoneyGoal> goals,
    required DateTime month,
    required double budget,
    DateTime? now,
  }) {
    final clock = now ?? DateTime.now();
    final monthEntries = inMonth(entries, month);
    final income = incomeOf(monthEntries);
    final spend = spendOf(monthEntries);
    final rec = recurringMonthly(recurring);
    final cats = spendByCategory(monthEntries);
    final top = cats.isEmpty
        ? '—'
        : (cats.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
              .first
              .key
              .label;
    final spendCount = monthEntries.where((e) => !e.isIncome).length;
    final avg = spendCount == 0 ? 0.0 : spend / spendCount;
    final savings = income <= 0
        ? 0.0
        : ((income - spend) / income).clamp(-2, 2).toDouble();
    final committed = income <= 0 ? 0.0 : rec / income;
    final upcoming = recurring.where((r) => r.active).toList()
      ..sort((a, b) => a.nextDue.compareTo(b.nextDue));
    final goalPressure = goals.fold(
      0.0,
      (sum, g) => sum + requiredMonthlyForGoal(g, clock),
    );
    final health = scoreHealth(
      savingsRate: savings,
      budgetUsed: budget <= 0 ? 0.0 : spend / budget,
      committedShare: committed,
      goalOnTrackCount: goals.where((g) => goalOnTrack(g, clock)).length,
      goalCount: goals.length,
      volatility: _volatility(monthEntries),
    );
    return AnalyticsSnapshot(
      monthIncome: income,
      monthSpend: spend,
      monthNet: income - spend,
      budget: budget,
      budgetLeft: budget - spend,
      savingsRate: savings,
      recurringMonthly: rec,
      committedShare: committed,
      spendByCategory: cats,
      health: health,
      forecast30: forecast(entries, recurring, 30, clock),
      forecast60: forecast(entries, recurring, 60, clock),
      forecast90: forecast(entries, recurring, 90, clock),
      topCategory: top,
      avgSpend: avg,
      entryCount: monthEntries.length,
      upcomingRecurring: upcoming.take(5).toList(),
      goalPressure: goalPressure,
    );
  }

  ForecastWindow forecast(
    List<MoneyEntry> entries,
    List<RecurringRule> recurring,
    int days,
    DateTime now,
  ) {
    final windowStart = now.subtract(const Duration(days: 30));
    final recent = entries
        .where((e) => !e.happenedAt.isBefore(windowStart))
        .toList();
    final income = recent
        .where((e) => e.isIncome)
        .fold(0.0, (s, e) => s + e.amount);
    final spend = recent
        .where((e) => !e.isIncome)
        .fold(0.0, (s, e) => s + e.amount);
    final scale = days / 30.0;
    final rec = recurringMonthly(recurring) * (days / 30.0);
    final typical = (spend * scale - rec).clamp(0, double.infinity).toDouble();
    final expectedIncome = income * scale;
    return ForecastWindow(
      days: days,
      expectedIncome: expectedIncome,
      recurring: rec,
      typicalSpend: typical,
      projectedRemaining: expectedIncome - rec - typical,
    );
  }

  HealthReport scoreHealth({
    required double savingsRate,
    required double budgetUsed,
    required double committedShare,
    required int goalOnTrackCount,
    required int goalCount,
    required double volatility,
  }) {
    var score = 50.0;
    final reasons = <String>[];
    if (savingsRate >= 0.2) {
      score += 18;
      reasons.add('Strong savings rate');
    } else if (savingsRate >= 0.05) {
      score += 8;
      reasons.add('Positive savings rate');
    } else {
      score -= 10;
      reasons.add('Savings rate is thin this month');
    }
    if (budgetUsed <= 0.85) {
      score += 14;
      reasons.add('Spending is inside budget');
    } else if (budgetUsed <= 1) {
      score += 4;
      reasons.add('Spending is approaching the budget line');
    } else {
      score -= 12;
      reasons.add('Spending has crossed the monthly budget');
    }
    if (committedShare <= 0.4) {
      score += 12;
      reasons.add('Recurring costs under control');
    } else {
      score -= 10;
      reasons.add('Recurring commitments take a large share of income');
    }
    if (goalCount == 0) {
      reasons.add('No goals yet — trajectory is unmeasured');
    } else if (goalOnTrackCount == goalCount) {
      score += 8;
      reasons.add('Goal contributions are on track');
    } else {
      score -= 4;
      reasons.add('Some goals need a higher monthly contribution');
    }
    if (volatility > 0.8) {
      score -= 6;
      reasons.add('Spending is volatile day to day');
    }
    return HealthReport(score: score.clamp(0, 100).round(), reasons: reasons);
  }

  double _volatility(List<MoneyEntry> monthEntries) {
    final spends = monthEntries
        .where((e) => !e.isIncome)
        .map((e) => e.amount)
        .toList();
    if (spends.length < 2) return 0;
    final mean = spends.reduce((a, b) => a + b) / spends.length;
    if (mean == 0) return 0;
    final variance =
        spends.fold(0.0, (s, v) => s + (v - mean) * (v - mean)) / spends.length;
    return math.sqrt(variance) / mean;
  }

  int _monthsUntil(DateTime now, DateTime target) {
    return (target.year - now.year) * 12 + (target.month - now.month);
  }
}
