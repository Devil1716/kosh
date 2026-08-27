import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/money_entry.dart';
import '../models/spend_category.dart';

class WalletStore extends ChangeNotifier {
  static const _entriesKey = 'kosh.entries.v1';
  static const _themeKey = 'kosh.theme.v1';
  static const _symbolKey = 'kosh.symbol.v1';

  final _uuid = const Uuid();
  final List<MoneyEntry> _entries = [];

  ThemeMode themeMode = ThemeMode.system;
  String currencySymbol = '₹';
  DateTime focusedMonth = DateTime(DateTime.now().year, DateTime.now().month);

  List<MoneyEntry> get entries => List.unmodifiable(_entries);

  List<MoneyEntry> get monthEntries {
    return _entries.where((entry) {
      return entry.happenedAt.year == focusedMonth.year &&
          entry.happenedAt.month == focusedMonth.month;
    }).toList()
      ..sort((a, b) => b.happenedAt.compareTo(a.happenedAt));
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

  Map<SpendCategory, double> get spendByCategory {
    final map = <SpendCategory, double>{};
    for (final entry in monthEntries.where((e) => !e.isIncome)) {
      map[entry.category] = (map[entry.category] ?? 0) + entry.amount;
    }
    return map;
  }

  Future<void> hydrate() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_entriesKey);
    _entries
      ..clear()
      ..addAll(_decode(raw));
    themeMode = ThemeMode.values.byName(prefs.getString(_themeKey) ?? 'system');
    currencySymbol = prefs.getString(_symbolKey) ?? '₹';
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

  Future<void> remove(String id) async {
    _entries.removeWhere((item) => item.id == id);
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
