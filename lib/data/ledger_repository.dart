import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/storage/local_scope.dart';
import '../models/money_entry.dart';

class LedgerRepository {
  LedgerRepository({LocalScope? scope})
    : scope = scope ?? LocalScope(LocalScope.guest);

  LocalScope scope;

  static const entriesKey = 'kosh.entries.v1';
  static const themeKey = 'kosh.theme.v1';
  static const symbolKey = 'kosh.symbol.v1';
  static const budgetKey = 'kosh.budget.v1';
  static const seededKey = 'kosh.seeded.v1';
  static const recurringKey = 'kosh.recurring.v1';
  static const goalsKey = 'kosh.goals.v1';
  static const pinKey = 'kosh.pin.v1';
  static const lockKey = 'kosh.lock.v1';
  static const alertsKey = 'kosh.alerts.v1';
  static const onboardKey = 'kosh.onboard.v1';
  static const importIdsKey = 'kosh.import.ids.v1';
  static const accountLinkedKey = 'kosh.account.linked.v1';

  String _k(String base) => scope.key(base);

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  void useScope(String scopeId) {
    scope = LocalScope(scopeId);
  }

  Future<Set<String>> loadImportIds() async {
    final raw = (await _prefs).getStringList(_k(importIdsKey)) ?? const [];
    return raw.toSet();
  }

  Future<void> saveImportIds(Set<String> ids) async {
    await (await _prefs).setStringList(_k(importIdsKey), ids.toList());
  }

  Future<bool> loadAccountLinked() async =>
      (await _prefs).getBool(_k(accountLinkedKey)) ?? false;

  Future<void> saveAccountLinked(bool value) async {
    await (await _prefs).setBool(_k(accountLinkedKey), value);
  }

  Future<List<MoneyEntry>> loadEntries() async {
    final raw = (await _prefs).getString(_k(entriesKey));
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => MoneyEntry.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveEntries(List<MoneyEntry> entries) async {
    await (await _prefs).setString(
      _k(entriesKey),
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<RecurringRule>> loadRecurring() async {
    final raw = (await _prefs).getString(_k(recurringKey));
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => RecurringRule.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveRecurring(List<RecurringRule> rules) async {
    await (await _prefs).setString(
      _k(recurringKey),
      jsonEncode(rules.map((e) => e.toJson()).toList()),
    );
  }

  Future<List<MoneyGoal>> loadGoals() async {
    final raw = (await _prefs).getString(_k(goalsKey));
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list
        .map((item) => MoneyGoal.fromJson(item as Map<String, dynamic>))
        .toList();
  }

  Future<void> saveGoals(List<MoneyGoal> goals) async {
    await (await _prefs).setString(
      _k(goalsKey),
      jsonEncode(goals.map((e) => e.toJson()).toList()),
    );
  }

  /// Device-level preferences stay shared; financial data is scope-isolated.
  Future<ThemeMode> loadTheme() async {
    return ThemeMode.values.byName(
      (await _prefs).getString(themeKey) ?? 'dark',
    );
  }

  Future<void> saveTheme(ThemeMode mode) async {
    await (await _prefs).setString(themeKey, mode.name);
  }

  Future<String> loadSymbol() async =>
      (await _prefs).getString(symbolKey) ?? '₹';

  Future<void> saveSymbol(String symbol) async {
    await (await _prefs).setString(symbolKey, symbol);
  }

  Future<double> loadBudget() async =>
      (await _prefs).getDouble(_k(budgetKey)) ?? 25000;

  Future<void> saveBudget(double amount) async {
    await (await _prefs).setDouble(_k(budgetKey), amount);
  }

  Future<bool> wasSeeded() async =>
      (await _prefs).getBool(_k(seededKey)) ?? false;

  Future<void> markSeeded() async {
    await (await _prefs).setBool(_k(seededKey), true);
  }

  Future<String> loadPin() async => (await _prefs).getString(_k(pinKey)) ?? '';

  Future<void> savePin(String pin) async {
    await (await _prefs).setString(_k(pinKey), pin);
  }

  Future<bool> loadLock() async => (await _prefs).getBool(_k(lockKey)) ?? false;

  Future<void> saveLock(bool value) async {
    await (await _prefs).setBool(_k(lockKey), value);
  }

  Future<bool> loadAlerts() async =>
      (await _prefs).getBool(_k(alertsKey)) ?? true;

  Future<void> saveAlerts(bool value) async {
    await (await _prefs).setBool(_k(alertsKey), value);
  }

  Future<bool> loadOnboarded() async =>
      (await _prefs).getBool(_k(onboardKey)) ?? false;

  Future<void> saveOnboarded() async {
    await (await _prefs).setBool(_k(onboardKey), true);
  }

  /// Copy guest-scoped financial keys into an authenticated UID scope.
  Future<void> migrateGuestInto(String uid) async {
    final prefs = await _prefs;
    final target = LocalScope(uid);
    for (final base in [
      entriesKey,
      recurringKey,
      goalsKey,
      budgetKey,
      seededKey,
      importIdsKey,
      accountLinkedKey,
      pinKey,
      lockKey,
      alertsKey,
      onboardKey,
    ]) {
      final guestKey = LocalScope(LocalScope.guest).key(base);
      final dest = target.key(base);
      if (prefs.containsKey(guestKey) && !prefs.containsKey(dest)) {
        final value = prefs.get(guestKey);
        if (value is String) await prefs.setString(dest, value);
        if (value is bool) await prefs.setBool(dest, value);
        if (value is double) await prefs.setDouble(dest, value);
        if (value is int) await prefs.setInt(dest, value);
        if (value is List<String>) await prefs.setStringList(dest, value);
      }
    }
  }
}
