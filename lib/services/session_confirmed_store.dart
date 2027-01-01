import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/player_identity.dart';

/// Guarda em chave NOVA do [SharedPreferences] os jogadores **confirmados** de
/// uma pelada (`session_confirmed_v1_<sessionId>`), salvos só no celular.
///
/// Eles ficam separados de `present_players_<sessionId>` até a chegada na
/// quadra ser marcada (a ordem dos toques forma a fila `presentPlayers`).
class SessionConfirmedStore {
  SessionConfirmedStore._();

  static const String keyPrefix = 'session_confirmed_v1_';

  static String key(String sessionId) => '$keyPrefix$sessionId';

  static List<Map<String, dynamic>> readFromPrefs(
    SharedPreferences prefs,
    String sessionId,
  ) {
    if (sessionId.isEmpty) return [];
    final raw = prefs.getString(key(sessionId));
    if (raw == null || raw.isEmpty) return [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return [];
      return decoded
          .whereType<Map>()
          .map((e) => Map<String, dynamic>.from(e))
          .where((p) => playerIdFromObject(p).isNotEmpty)
          .toList();
    } catch (_) {
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> read(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    return readFromPrefs(prefs, sessionId);
  }

  static Future<void> save(
    String sessionId,
    List<Map<String, dynamic>> players,
  ) async {
    if (sessionId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key(sessionId), jsonEncode(players));
  }

  static Future<List<Map<String, dynamic>>> add(
    String sessionId,
    List<Map<String, dynamic>> toAdd,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final current = readFromPrefs(prefs, sessionId);
    final existingIds = current.map(playerIdFromObject).toSet();
    for (final p in toAdd) {
      final id = playerIdFromObject(p);
      if (id.isNotEmpty && existingIds.add(id)) {
        current.add(Map<String, dynamic>.from(p));
      }
    }
    if (sessionId.isNotEmpty) {
      await prefs.setString(key(sessionId), jsonEncode(current));
    }
    return current;
  }

  static Future<List<Map<String, dynamic>>> removeByIds(
    String sessionId,
    Set<String> idsToRemove,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final current = readFromPrefs(prefs, sessionId);
    current.removeWhere((p) => idsToRemove.contains(playerIdFromObject(p)));
    if (sessionId.isNotEmpty) {
      await prefs.setString(key(sessionId), jsonEncode(current));
    }
    return current;
  }

  static Future<void> clear(String sessionId) async {
    if (sessionId.isEmpty) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(key(sessionId));
  }
}
