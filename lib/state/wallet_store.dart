import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../core/ai/ai_provider.dart';
import '../core/analytics/finance_engine.dart';
import '../data/demo_ledger.dart';
import '../data/demo_world.dart';
import '../data/ledger_repository.dart';
import '../features/accounts/domain/financial_data_provider.dart';
import '../features/accounts/domain/import_pipeline.dart';
import '../models/money_entry.dart';
import '../models/spend_category.dart';

class WalletStore extends ChangeNotifier {
  WalletStore({
    Uuid? uuid,
    LedgerRepository? repository,
    FinanceEngine? engine,
    AiInsightProvider? ai,
    FinancialDataProvider? accounts,
    ImportPipeline? importPipeline,
  }) : _uuid = uuid ?? const Uuid(),
       _repo = repository ?? LedgerRepository(),
       _engine = engine ?? const FinanceEngine(),
       _ai = ai ?? const LocalExplainProvider(),
       _accounts = accounts ?? MockFinancialDataProvider(),
       _pipeline = importPipeline ?? const ImportPipeline();

  final Uuid _uuid;
  final LedgerRepository _repo;
  final FinanceEngine _engine;
  final AiInsightProvider _ai;
  final FinancialDataProvider _accounts;
  final ImportPipeline _pipeline;
  final List<MoneyEntry> _entries = [];
  final List<RecurringRule> _recurring = [];
  final List<MoneyGoal> _goals = [];
  final Set<String> _importIds = {};

  bool ready = false;
  bool locked = false;
  bool showOnboarding = false;
  ThemeMode themeMode = ThemeMode.dark;
  String currencySymbol = '₹';
  double monthlyBudget = 25000;
  DateTime focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  String pin = '';
  bool lockEnabled = false;
  bool alertsEnabled = true;
  AiAnswer? lastAi;
  bool aiBusy = false;
  String? aiError;
  bool accountLinked = false;
  bool importBusy = false;
  int lastImportCount = 0;
  String? importError;
  String scopeId = 'guest';

  List<MoneyEntry> get entries => List.unmodifiable(_entries);
  List<RecurringRule> get recurring => List.unmodifiable(_recurring);
  List<MoneyGoal> get goals => List.unmodifiable(_goals);
  FinanceEngine get engine => _engine;

  List<MoneyEntry> get monthEntries => _engine.inMonth(_entries, focusedMonth);

  AnalyticsSnapshot get analytics => _engine.analyze(
    entries: _entries,
    recurring: _recurring,
    goals: _goals,
    month: focusedMonth,
    budget: monthlyBudget,
  );

  List<MoneyEntry> searchMonth(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) return monthEntries;
    return monthEntries.where((entry) {
      return entry.note.toLowerCase().contains(needle) ||
          entry.merchant.toLowerCase().contains(needle) ||
          entry.category.label.toLowerCase().contains(needle) ||
          entry.tags.any((tag) => tag.toLowerCase().contains(needle)) ||
          entry.amount.toStringAsFixed(0).contains(needle);
    }).toList();
  }

  List<MoneyEntry> filterMonth({
    required String query,
    SpendCategory? category,
    EntryKind? kind,
    double? minAmount,
    double? maxAmount,
    String merchant = '',
    DateTime? from,
    DateTime? to,
  }) {
    return searchMonth(query).where((entry) {
      if (category != null && entry.category != category) return false;
      if (kind != null && entry.kind != kind) return false;
      if (minAmount != null && entry.amount < minAmount) return false;
      if (maxAmount != null && entry.amount > maxAmount) return false;
      if (merchant.trim().isNotEmpty &&
          !entry.merchant.toLowerCase().contains(
            merchant.trim().toLowerCase(),
          )) {
        return false;
      }
      if (from != null && entry.happenedAt.isBefore(from)) return false;
      if (to != null && entry.happenedAt.isAfter(to)) return false;
      return true;
    }).toList();
  }

  double get monthIncome => _engine.incomeOf(monthEntries);
  double get monthSpend => _engine.spendOf(monthEntries);
  double get monthNet => monthIncome - monthSpend;
  double get allTimeNet => _entries.fold(0, (sum, e) {
    return e.isIncome ? sum + e.amount : sum - e.amount;
  });
  double get budgetLeft => monthlyBudget - monthSpend;
  double get budgetUsed =>
      monthlyBudget <= 0 ? 0 : (monthSpend / monthlyBudget).clamp(0, 1.5);
  Map<SpendCategory, double> get spendByCategory =>
      _engine.spendByCategory(monthEntries);
  Set<int> get activeDays =>
      monthEntries.map((entry) => entry.happenedAt.day).toSet();
  List<double> get dailySpendSeries {
    final last = DateTime(focusedMonth.year, focusedMonth.month + 1, 0).day;
    final days = List<double>.filled(last, 0);
    for (final entry in monthEntries.where((e) => !e.isIncome)) {
      days[entry.happenedAt.day - 1] += entry.amount;
    }
    return days;
  }

  double get avgSpend => analytics.avgSpend;
  String get topCategoryLabel => analytics.topCategory;

  List<String> get inAppAlerts {
    if (!alertsEnabled) return const [];
    final snap = analytics;
    final alerts = <String>[];
    if (snap.budgetLeft < 0) {
      alerts.add('Monthly spend has crossed the budget line.');
    } else if (snap.budget > 0 && snap.monthSpend / snap.budget >= 0.8) {
      alerts.add('You have used 80% or more of this month’s budget.');
    }
    for (final rule in snap.upcomingRecurring.take(2)) {
      alerts.add(
        '${rule.merchant} is due next on ${rule.nextDue.day}/${rule.nextDue.month}.',
      );
    }
    for (final goal in _goals) {
      if (goal.progress >= 1) {
        alerts.add('${goal.name} reached its target.');
      }
    }
    return alerts;
  }

  Future<void> hydrate() async {
    try {
      scopeId = _repo.scope.scopeId;
      _entries
        ..clear()
        ..addAll(await _repo.loadEntries());
      _recurring
        ..clear()
        ..addAll(await _repo.loadRecurring());
      _goals
        ..clear()
        ..addAll(await _repo.loadGoals());
      themeMode = await _repo.loadTheme();
      currencySymbol = await _repo.loadSymbol();
      monthlyBudget = await _repo.loadBudget();
      pin = await _repo.loadPin();
      lockEnabled = await _repo.loadLock();
      alertsEnabled = await _repo.loadAlerts();
      showOnboarding = !await _repo.loadOnboarded();
      accountLinked = await _repo.loadAccountLinked();
      _importIds
        ..clear()
        ..addAll(await _repo.loadImportIds());
      locked = lockEnabled && pin.isNotEmpty;
      if (_entries.isEmpty && !await _repo.wasSeeded()) {
        await _seedFresh();
      }
    } catch (_) {
      if (_entries.isEmpty) {
        await _seedFresh();
      }
    }
    ready = true;
    notifyListeners();
  }

  /// Switch active local identity. Clears in-memory financial state then reloads.
  Future<void> switchScope(String nextScope, {bool seedIfEmpty = true}) async {
    ready = false;
    notifyListeners();
    _repo.useScope(nextScope);
    scopeId = nextScope;
    _entries.clear();
    _recurring.clear();
    _goals.clear();
    _importIds.clear();
    accountLinked = false;
    lastImportCount = 0;
    try {
      _entries.addAll(await _repo.loadEntries());
      _recurring.addAll(await _repo.loadRecurring());
      _goals.addAll(await _repo.loadGoals());
      monthlyBudget = await _repo.loadBudget();
      pin = await _repo.loadPin();
      lockEnabled = await _repo.loadLock();
      alertsEnabled = await _repo.loadAlerts();
      showOnboarding = !await _repo.loadOnboarded();
      accountLinked = await _repo.loadAccountLinked();
      _importIds.addAll(await _repo.loadImportIds());
      locked = lockEnabled && pin.isNotEmpty;
      if (seedIfEmpty && _entries.isEmpty && !await _repo.wasSeeded()) {
        await _seedFresh();
      }
    } catch (_) {
      if (seedIfEmpty && _entries.isEmpty) {
        await _seedFresh();
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> replaceEntries(List<MoneyEntry> next) async {
    _entries
      ..clear()
      ..addAll(next);
    await _repo.saveEntries(_entries);
    notifyListeners();
  }

  Future<void> migrateGuestDataTo(String uid) async {
    await _repo.migrateGuestInto(uid);
  }

  Future<void> _seedFresh() async {
    final now = DateTime.now();
    _entries
      ..clear()
      ..addAll(DemoWorld.transactions(now: now, nextId: _uuid.v4));
    if (_entries.isEmpty) {
      _entries.addAll(DemoLedger.month(now: now, nextId: _uuid.v4));
    }
    _recurring
      ..clear()
      ..addAll(DemoWorld.recurring(now));
    _goals
      ..clear()
      ..addAll(DemoWorld.goals(now));
    await _repo.markSeeded();
    await _persistAll();
  }

  Future<void> dismissOnboarding() async {
    showOnboarding = false;
    await _repo.saveOnboarded();
    notifyListeners();
  }

  Future<bool> connectAccount() async {
    importBusy = true;
    importError = null;
    notifyListeners();
    try {
      final ok = await _accounts.connect();
      accountLinked = ok;
      await _repo.saveAccountLinked(ok);
      if (ok) {
        await importProviderTransactions();
      }
      return ok;
    } catch (_) {
      importError = 'Could not connect the demo financial provider.';
      return false;
    } finally {
      importBusy = false;
      notifyListeners();
    }
  }

  Future<void> disconnectAccount() async {
    await _accounts.disconnect();
    accountLinked = false;
    await _repo.saveAccountLinked(false);
    notifyListeners();
  }

  Future<int> importProviderTransactions() async {
    importBusy = true;
    importError = null;
    notifyListeners();
    try {
      final raw = await _accounts.fetchTransactions();
      final recent = _entries.map(
        (e) => (merchant: e.merchant, amount: e.amount, at: e.happenedAt),
      );
      final normalized = _pipeline.normalize(
        raw,
        knownExternalIds: _importIds,
        recent: recent,
      );
      for (final row in normalized) {
        _importIds.add(row.externalId);
        _entries.add(
          MoneyEntry(
            id: _uuid.v4(),
            amount: row.amount,
            kind: row.isCredit ? EntryKind.income : EntryKind.spend,
            category: row.category,
            note: row.note.isEmpty ? row.merchant : row.note,
            happenedAt: row.happenedAt,
            merchant: row.merchant,
            account: 'Linked',
            tags: ['import', row.externalId],
            recurring: row.recurring,
            paymentMethod: PaymentMethod.upi,
            createdAt: DateTime.now(),
            updatedAt: DateTime.now(),
          ),
        );
      }
      lastImportCount = normalized.length;
      await _repo.saveImportIds(_importIds);
      await _persistEntries();
      return normalized.length;
    } catch (_) {
      importError = 'Import failed. Local ledger is unchanged.';
      return 0;
    } finally {
      importBusy = false;
      notifyListeners();
    }
  }

  Future<void> addEntry({
    required double amount,
    required EntryKind kind,
    required SpendCategory category,
    required String note,
    required DateTime happenedAt,
    String merchant = '',
    String account = 'Primary',
    List<String> tags = const [],
    bool recurring = false,
    PaymentMethod paymentMethod = PaymentMethod.upi,
  }) async {
    final stamp = DateTime.now();
    _entries.add(
      MoneyEntry(
        id: _uuid.v4(),
        amount: amount,
        kind: kind,
        category: category,
        note: note.trim(),
        happenedAt: happenedAt,
        merchant: merchant.trim().isEmpty ? note.trim() : merchant.trim(),
        account: account,
        tags: tags,
        recurring: recurring,
        paymentMethod: paymentMethod,
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
    await _persistEntries();
  }

  Future<void> replace(MoneyEntry entry) async {
    final index = _entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) return;
    _entries[index] = entry.copyWith(updatedAt: DateTime.now());
    await _persistEntries();
  }

  Future<void> duplicate(MoneyEntry entry) async {
    final stamp = DateTime.now();
    _entries.add(
      MoneyEntry(
        id: _uuid.v4(),
        amount: entry.amount,
        kind: entry.kind,
        category: entry.category,
        note: entry.note,
        happenedAt: stamp,
        merchant: entry.merchant,
        account: entry.account,
        tags: entry.tags,
        recurring: entry.recurring,
        paymentMethod: entry.paymentMethod,
        createdAt: stamp,
        updatedAt: stamp,
      ),
    );
    await _persistEntries();
  }

  Future<MoneyEntry?> remove(String id) async {
    final index = _entries.indexWhere((item) => item.id == id);
    if (index == -1) return null;
    final removed = _entries.removeAt(index);
    await _persistEntries();
    return removed;
  }

  Future<void> restore(MoneyEntry entry) async {
    if (_entries.any((item) => item.id == entry.id)) return;
    _entries.add(entry);
    await _persistEntries();
  }

  Future<void> upsertRecurring(RecurringRule rule) async {
    final index = _recurring.indexWhere((item) => item.id == rule.id);
    if (index == -1) {
      _recurring.add(rule);
    } else {
      _recurring[index] = rule;
    }
    await _repo.saveRecurring(_recurring);
    notifyListeners();
  }

  Future<void> removeRecurring(String id) async {
    _recurring.removeWhere((item) => item.id == id);
    await _repo.saveRecurring(_recurring);
    notifyListeners();
  }

  Future<void> upsertGoal(MoneyGoal goal) async {
    final index = _goals.indexWhere((item) => item.id == goal.id);
    if (index == -1) {
      _goals.add(goal);
    } else {
      _goals[index] = goal;
    }
    await _repo.saveGoals(_goals);
    notifyListeners();
  }

  Future<void> contributeGoal(String id, double amount) async {
    final index = _goals.indexWhere((item) => item.id == id);
    if (index == -1) return;
    _goals[index] = _goals[index].copyWith(
      currentAmount: _goals[index].currentAmount + amount,
    );
    await _repo.saveGoals(_goals);
    notifyListeners();
  }

  Future<void> removeGoal(String id) async {
    _goals.removeWhere((item) => item.id == id);
    await _repo.saveGoals(_goals);
    notifyListeners();
  }

  Future<void> loadDemoMonth() async {
    _entries.removeWhere(
      (entry) =>
          entry.happenedAt.year == focusedMonth.year &&
          entry.happenedAt.month == focusedMonth.month,
    );
    final stamp = DateTime(focusedMonth.year, focusedMonth.month, 20);
    _entries.addAll(DemoWorld.transactions(now: stamp, nextId: _uuid.v4));
    if (_recurring.isEmpty) {
      _recurring.addAll(DemoWorld.recurring(stamp));
    }
    if (_goals.isEmpty) {
      _goals.addAll(DemoWorld.goals(stamp));
    }
    await _persistAll();
  }

  Future<void> shiftMonth(int delta) async {
    focusedMonth = DateTime(focusedMonth.year, focusedMonth.month + delta);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    await _repo.saveTheme(mode);
    notifyListeners();
  }

  Future<void> setSymbol(String symbol) async {
    currencySymbol = symbol;
    await _repo.saveSymbol(symbol);
    notifyListeners();
  }

  Future<void> setBudget(double amount) async {
    monthlyBudget = amount;
    await _repo.saveBudget(amount);
    notifyListeners();
  }

  Future<void> setAlerts(bool value) async {
    alertsEnabled = value;
    await _repo.saveAlerts(value);
    notifyListeners();
  }

  Future<void> setPin(String value, {required bool enabled}) async {
    pin = value;
    lockEnabled = enabled && value.length >= 4;
    await _repo.savePin(pin);
    await _repo.saveLock(lockEnabled);
    locked = lockEnabled;
    notifyListeners();
  }

  bool unlock(String attempt) {
    if (attempt == pin) {
      locked = false;
      notifyListeners();
      return true;
    }
    return false;
  }

  Future<void> wipe() async {
    _entries.clear();
    _recurring.clear();
    _goals.clear();
    await _persistAll();
  }

  Future<void> ask(String question) async {
    aiBusy = true;
    aiError = null;
    notifyListeners();
    try {
      final snap = analytics;
      lastAi = await _ai.explain(question, {
        'monthSpend': snap.monthSpend,
        'monthIncome': snap.monthIncome,
        'recurringMonthly': snap.recurringMonthly,
        'topCategory': snap.topCategory,
        'forecast30Remaining': snap.forecast30.projectedRemaining,
        'healthScore': snap.health.score,
      });
    } catch (_) {
      aiError =
          'The explainer timed out. Ledger math is still available offline.';
    }
    aiBusy = false;
    notifyListeners();
  }

  Map<String, Object?> contextPacket() {
    final snap = analytics;
    return {
      'monthIncome': snap.monthIncome,
      'monthSpend': snap.monthSpend,
      'recurringMonthly': snap.recurringMonthly,
      'topCategory': snap.topCategory,
      'forecast30Remaining': snap.forecast30.projectedRemaining,
    };
  }

  String nextId() => _uuid.v4();

  Future<void> _persistEntries() async {
    await _repo.saveEntries(_entries);
    notifyListeners();
  }

  Future<void> _persistAll() async {
    await _repo.saveEntries(_entries);
    await _repo.saveRecurring(_recurring);
    await _repo.saveGoals(_goals);
    notifyListeners();
  }
}

class WalletScope extends InheritedNotifier<WalletStore> {
  const WalletScope({
    super.key,
    required WalletStore store,
    required super.child,
  }) : super(notifier: store);

  static WalletStore of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<WalletScope>();
    assert(scope != null, 'WalletScope missing');
    return scope!.notifier!;
  }
}
