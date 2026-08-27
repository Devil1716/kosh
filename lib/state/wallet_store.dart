import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../data/demo_ledger.dart';
import '../models/money_entry.dart';
import '../models/spend_category.dart';

class WalletStore extends ChangeNotifier {
  static const _entriesKey = 'kosh.entries.v1';
  static const _themeKey = 'kosh.theme.v1';
  static const _symbolKey = 'kosh.symbol.v1';
  static const _budgetKey = 'kosh.budget.v1';
  static const _seededKey = 'kosh.seeded.v1';

  WalletStore({Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  final Uuid _uuid;
  final List<MoneyEntry> _entries = [];

  bool ready = false;

  ThemeMode themeMode = ThemeMode.light;
  String currencySymbol = '₹';
  double monthlyBudget = 25000;
  DateTime focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  List<MoneyEntry> get entries => List.unmodifiable(_entries);

  List<MoneyEntry> get monthEntries {
    return _entries.where((entry) {
      return entry.happenedAt.year == focusedMonth.year &&
          entry.happenedAt.month == focusedMonth.month;
    }).toList()
      ..sort((a, b) => b.happenedAt.compareTo(a.happenedAt));
  }

  List<MoneyEntry> searchMonth(String query) {
    final needle = query.trim().toLowerCase();
    if (needle.isEmpty) {
      return monthEntries;
    }
    return monthEntries.where((entry) {
      return entry.note.toLowerCase().contains(needle) ||
          entry.category.label.toLowerCase().contains(needle);
    }).toList();
  }

  double get monthIncome => monthEntries
      .where((e) => e.isIncome)
      .fold(0, (sum, e) => sum + e.amount);

  double get monthSpend => monthEntries
      .where((e) => !e.isIncome)
      .fold(0, (sum, e) => sum + e.amount);

  double get monthNet => monthIncome - monthSpend;

  double get allTimeNet => _entries.fold(0, (sum, e) {
        return e.isIncome ? sum + e.amount : sum - e.amount;
      });

  double get budgetLeft => monthlyBudget - monthSpend;

  double get budgetUsed =>
      monthlyBudget <= 0 ? 0 : (monthSpend / monthlyBudget).clamp(0, 1.5);

  Map<SpendCategory, double> get spendByCategory {
    final map = <SpendCategory, double>{};
    for (final entry in monthEntries.where((e) => !e.isIncome)) {
      map[entry.category] = (map[entry.category] ?? 0) + entry.amount;
    }
    return map;
  }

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

  double get avgSpend {
    final spends = monthEntries.where((e) => !e.isIncome).length;
    if (spends == 0) {
      return 0;
    }
    return monthSpend / spends;
  }

  String get topCategoryLabel {
    if (spendByCategory.isEmpty) {
      return '—';
    }
    final ranked = spendByCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    return ranked.first.key.label;
  }

  Future<void> hydrate() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_entriesKey);
      _entries
        ..clear()
        ..addAll(_decode(raw));
      themeMode =
          ThemeMode.values.byName(prefs.getString(_themeKey) ?? 'light');
      currencySymbol = prefs.getString(_symbolKey) ?? '₹';
      monthlyBudget = prefs.getDouble(_budgetKey) ?? 25000;
      if (_entries.isEmpty && prefs.getBool(_seededKey) != true) {
        _entries.addAll(
          DemoLedger.month(now: DateTime.now(), nextId: _uuid.v4),
        );
        await prefs.setBool(_seededKey, true);
        await prefs.setString(
          _entriesKey,
          jsonEncode(_entries.map((e) => e.toJson()).toList()),
        );
      }
    } catch (_) {
      if (_entries.isEmpty) {
        _entries.addAll(
          DemoLedger.month(now: DateTime.now(), nextId: _uuid.v4),
        );
      }
    }
    ready = true;
    notifyListeners();
  }

  Future<void> addEntry({
    required double amount,
    required EntryKind kind,
    required SpendCategory category,
    required String note,
    required DateTime happenedAt,
  }) async {
    _entries.add(
      MoneyEntry(
        id: _uuid.v4(),
        amount: amount,
        kind: kind,
        category: category,
        note: note.trim(),
        happenedAt: happenedAt,
      ),
    );
    await _persist();
  }

  Future<void> replace(MoneyEntry entry) async {
    final index = _entries.indexWhere((item) => item.id == entry.id);
    if (index == -1) {
      return;
    }
    _entries[index] = entry;
    await _persist();
  }

  Future<MoneyEntry?> remove(String id) async {
    final index = _entries.indexWhere((item) => item.id == id);
    if (index == -1) {
      return null;
    }
    final removed = _entries.removeAt(index);
    await _persist();
    return removed;
  }

  Future<void> restore(MoneyEntry entry) async {
    if (_entries.any((item) => item.id == entry.id)) {
      return;
    }
    _entries.add(entry);
    await _persist();
  }

  Future<void> loadDemoMonth() async {
    _entries.removeWhere(
      (entry) =>
          entry.happenedAt.year == focusedMonth.year &&
          entry.happenedAt.month == focusedMonth.month,
    );
    final stamp = DateTime(focusedMonth.year, focusedMonth.month, 20);
    _entries.addAll(DemoLedger.month(now: stamp, nextId: _uuid.v4));
    await _persist();
  }

  Future<void> shiftMonth(int delta) async {
    focusedMonth = DateTime(focusedMonth.year, focusedMonth.month + delta);
    notifyListeners();
  }

  Future<void> setTheme(ThemeMode mode) async {
    themeMode = mode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey, mode.name);
    notifyListeners();
  }

  Future<void> setSymbol(String symbol) async {
    currencySymbol = symbol;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_symbolKey, symbol);
    notifyListeners();
  }

  Future<void> setBudget(double amount) async {
    monthlyBudget = amount;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_budgetKey, amount);
    notifyListeners();
  }

  Future<void> wipe() async {
    _entries.clear();
    await _persist();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final encoded = jsonEncode(_entries.map((e) => e.toJson()).toList());
    await prefs.setString(_entriesKey, encoded);
    notifyListeners();
  }

  List<MoneyEntry> _decode(String? raw) {
    if (raw == null || raw.isEmpty) {
      return const [];
    }
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => MoneyEntry.fromJson(item as Map<String, dynamic>))
        .toList();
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
