import 'package:shared_preferences/shared_preferences.dart';

/// Persiste o último grupo aberto por usuário no app pessoal (Item 16).
///
/// Usa uma chave nova (`last_group_id_v1_<userId>`) para não alterar nenhuma
/// chave existente de `SharedPreferences`.
class LastGroupStore {
  static String keyForUser(String userId) => 'last_group_id_v1_$userId';

  static Future<String?> read(String? userId) async {
    if (userId == null || userId.isEmpty) return null;
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString(keyForUser(userId));
    if (value == null || value.isEmpty) return null;
    return value;
  }

  static Future<void> save(String? userId, String groupId) async {
    if (userId == null || userId.isEmpty || groupId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(keyForUser(userId), groupId);
  }

  static Future<void> clear(String? userId) async {
    if (userId == null || userId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(keyForUser(userId));
  }
}
