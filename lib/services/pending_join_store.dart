import 'package:shared_preferences/shared_preferences.dart';

/// Armazena o nome do grupo em que o usuário pediu entrada e aguarda aprovação.
/// Chave nova de SharedPreferences por conta: `pending_join_group_v1:<userId>`.
class PendingJoinStore {
  static String _key(String userId) => 'pending_join_group_v1:$userId';

  static Future<String?> read(String? userId) async {
    if (userId == null || userId.isEmpty) return null;
    try {
      final prefs = await SharedPreferences.getInstance();
      final value = prefs.getString(_key(userId))?.trim();
      if (value == null || value.isEmpty) return null;
      return value;
    } catch (_) {
      return null;
    }
  }

  static Future<void> save(String? userId, String groupName) async {
    if (userId == null || userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_key(userId), groupName.trim());
    } catch (_) {}
  }

  static Future<void> clear(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_key(userId));
    } catch (_) {}
  }
}
