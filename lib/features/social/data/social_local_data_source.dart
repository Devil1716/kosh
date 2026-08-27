import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/storage/local_scope.dart';
import '../domain/social_models.dart';
import 'demo_social.dart';

class SocialLocalDataSource {
  SocialLocalDataSource({LocalScope? scope})
    : scope = scope ?? LocalScope(LocalScope.guest);

  LocalScope scope;

  static const usersKey = 'kosh.social.users.v1';
  static const friendsKey = 'kosh.social.friends.v1';
  static const groupsKey = 'kosh.social.groups.v1';
  static const expensesKey = 'kosh.social.expenses.v1';
  static const paymentsKey = 'kosh.social.payments.v1';
  static const profileKey = 'kosh.social.profile.v1';
  static const seededKey = 'kosh.social.seeded.v1';
  static const notifyKey = 'kosh.social.notify.v1';

  String _k(String base) => scope.key(base);

  Future<SharedPreferences> get _prefs => SharedPreferences.getInstance();

  void useScope(String scopeId) {
    scope = LocalScope(scopeId);
  }

  Future<bool> seeded() async => (await _prefs).getBool(_k(seededKey)) ?? false;

  Future<void> markSeeded() async =>
      (await _prefs).setBool(_k(seededKey), true);

  Future<KoshUser> loadProfile() async {
    final raw = (await _prefs).getString(_k(profileKey));
    if (raw == null) return DemoSocial.you;
    return KoshUser.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> saveProfile(KoshUser user) async {
    await (await _prefs).setString(_k(profileKey), jsonEncode(user.toJson()));
  }

  Future<List<KoshUser>> loadUsers() async =>
      _loadList(_k(usersKey), KoshUser.fromJson);

  Future<void> saveUsers(List<KoshUser> items) async =>
      _saveList(_k(usersKey), items.map((e) => e.toJson()).toList());

  Future<List<Friendship>> loadFriends() async =>
      _loadList(_k(friendsKey), Friendship.fromJson);

  Future<void> saveFriends(List<Friendship> items) async =>
      _saveList(_k(friendsKey), items.map((e) => e.toJson()).toList());

  Future<List<KoshGroup>> loadGroups() async =>
      _loadList(_k(groupsKey), KoshGroup.fromJson);

  Future<void> saveGroups(List<KoshGroup> items) async =>
      _saveList(_k(groupsKey), items.map((e) => e.toJson()).toList());

  Future<List<SplitExpense>> loadExpenses() async =>
      _loadList(_k(expensesKey), SplitExpense.fromJson);

  Future<void> saveExpenses(List<SplitExpense> items) async =>
      _saveList(_k(expensesKey), items.map((e) => e.toJson()).toList());

  Future<List<PaymentRecord>> loadPayments() async =>
      _loadList(_k(paymentsKey), PaymentRecord.fromJson);

  Future<void> savePayments(List<PaymentRecord> items) async =>
      _saveList(_k(paymentsKey), items.map((e) => e.toJson()).toList());

  Future<bool> notificationsEnabled() async =>
      (await _prefs).getBool(_k(notifyKey)) ?? true;

  Future<void> setNotifications(bool value) async =>
      (await _prefs).setBool(_k(notifyKey), value);

  Future<void> migrateGuestInto(String uid) async {
    final prefs = await _prefs;
    final target = LocalScope(uid);
    for (final base in [
      usersKey,
      friendsKey,
      groupsKey,
      expensesKey,
      paymentsKey,
      profileKey,
      seededKey,
      notifyKey,
    ]) {
      final guestKey = LocalScope(LocalScope.guest).key(base);
      final dest = target.key(base);
      if (prefs.containsKey(guestKey) && !prefs.containsKey(dest)) {
        final value = prefs.get(guestKey);
        if (value is String) await prefs.setString(dest, value);
        if (value is bool) await prefs.setBool(dest, value);
      }
    }
  }

  Future<List<T>> _loadList<T>(
    String key,
    T Function(Map<String, dynamic>) parse,
  ) async {
    final raw = (await _prefs).getString(key);
    if (raw == null || raw.isEmpty) return const [];
    final list = jsonDecode(raw) as List<dynamic>;
    return list.map((e) => parse(e as Map<String, dynamic>)).toList();
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> items) async {
    await (await _prefs).setString(key, jsonEncode(items));
  }
}
