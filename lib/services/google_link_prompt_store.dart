import 'package:shared_preferences/shared_preferences.dart';

/// Controla a exibição do aviso "Conectar com o Google" na tela inicial.
/// Chaves novas de SharedPreferences por conta (neste celular):
/// - `google_link_dismissed_forever_v1:<userId>`
/// - `google_link_snooze_until_v1:<userId>`
class GoogleLinkPromptStore {
  static const Duration snoozeDuration = Duration(days: 7);

  static String _dismissKey(String userId) =>
      'google_link_dismissed_forever_v1:$userId';

  static String _snoozeKey(String userId) =>
      'google_link_snooze_until_v1:$userId';

  static Future<bool> shouldShow(
    String? userId, {
    DateTime? now,
  }) async {
    if (userId == null || userId.isEmpty) return false;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_dismissKey(userId)) == true) return false;

    final snoozeIso = prefs.getString(_snoozeKey(userId));
    if (snoozeIso != null && snoozeIso.isNotEmpty) {
      final until = DateTime.tryParse(snoozeIso);
      final current = now ?? DateTime.now();
      if (until != null && current.isBefore(until)) {
        return false;
      }
    }
    return true;
  }

  static Future<void> snooze(String? userId, {DateTime? now}) async {
    if (userId == null || userId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final until = (now ?? DateTime.now()).add(snoozeDuration);
    await prefs.setString(_snoozeKey(userId), until.toIso8601String());
  }

  static Future<void> dismissForever(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_dismissKey(userId), true);
  }
}
