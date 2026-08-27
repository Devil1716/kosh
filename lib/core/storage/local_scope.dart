import 'package:shared_preferences/shared_preferences.dart';

/// Scopes SharedPreferences keys so guest and each Firebase UID stay isolated.
class LocalScope {
  static const guest = 'guest';
  static const sessionModeKey = 'kosh.session.mode.v1';
  static const lastUidKey = 'kosh.session.lastUid.v1';
  static const guestChosenKey = 'kosh.session.guestChosen.v3';

  LocalScope(this.scopeId);

  final String scopeId;

  bool get isGuest => scopeId == guest;

  /// Guest keeps legacy unprefixed keys for backward compatibility.
  String key(String base) {
    if (isGuest) return base;
    return '$base.$scopeId';
  }

  static Future<void> saveSessionMode(String mode, {String? uid}) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(sessionModeKey, mode);
    if (uid != null) {
      await prefs.setString(lastUidKey, uid);
    }
  }

  static Future<String?> loadSessionMode() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(sessionModeKey);
  }

  static Future<String?> loadLastUid() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(lastUidKey);
  }

  static Future<void> setGuestChosen(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(guestChosenKey, value);
  }

  static Future<bool> guestChosen() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(guestChosenKey) ?? false;
  }
}
