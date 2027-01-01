import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/whatsapp_list_parser.dart';

/// Guarda em chave NOVA do [SharedPreferences] os apelidos aprendidos da lista
/// do WhatsApp por grupo (`whatsapp_aliases_v1_<groupId>`).
///
/// Mapa salvo: `{ "<nomeNormalizado>": "<playerId>" }`.
class WhatsappAliasStore {
  WhatsappAliasStore._();

  static const String keyPrefix = 'whatsapp_aliases_v1_';

  static String key(String groupId) => '$keyPrefix$groupId';

  static Map<String, String> readFromPrefs(
    SharedPreferences prefs,
    String groupId,
  ) {
    if (groupId.isEmpty) return {};
    final raw = prefs.getString(key(groupId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, String>{};
      decoded.forEach((k, v) {
        final normKey = normalizeWhatsappName(k.toString());
        final playerId = v?.toString() ?? '';
        if (normKey.isNotEmpty && playerId.isNotEmpty) {
          result[normKey] = playerId;
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, String>> read(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    return readFromPrefs(prefs, groupId);
  }

  static Future<void> saveAlias(
    String groupId,
    String aliasName,
    String playerId,
  ) async {
    await saveAliases(groupId, {aliasName: playerId});
  }

  static Future<void> saveAliases(
    String groupId,
    Map<String, String> newAliases,
  ) async {
    if (groupId.isEmpty || newAliases.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    final current = readFromPrefs(prefs, groupId);
    bool changed = false;
    newAliases.forEach((aliasName, playerId) {
      final norm = normalizeWhatsappName(aliasName);
      if (norm.isNotEmpty && playerId.isNotEmpty) {
        current[norm] = playerId;
        changed = true;
      }
    });
    if (changed) {
      await prefs.setString(key(groupId), jsonEncode(current));
    }
  }
}
