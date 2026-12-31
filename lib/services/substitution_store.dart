import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../utils/player_identity.dart';

/// Registro local de um jogador substituído durante a partida em andamento (SH8).
/// Usado apenas para compor a escalação gravada ao finalizar a partida (sem
/// criar coluna ou tipo de evento novo no banco).
class SubbedOutEntry {
  final Map<String, dynamic> player;
  final String team; // 'red' ou 'white'
  final bool isGoalkeeper;

  const SubbedOutEntry({
    required this.player,
    required this.team,
    this.isGoalkeeper = false,
  });

  String get playerId => playerIdFromObject(player);

  Map<String, dynamic> toJson() => {
        'player': player,
        'team': team,
        'is_goalkeeper': isGoalkeeper,
      };

  factory SubbedOutEntry.fromJson(Map<String, dynamic> map) {
    return SubbedOutEntry(
      player: map['player'] is Map
          ? Map<String, dynamic>.from(map['player'] as Map)
          : <String, dynamic>{},
      team: map['team']?.toString() == 'white' ? 'white' : 'red',
      isGoalkeeper: map['is_goalkeeper'] == true,
    );
  }
}

/// Armazena em chaves NOVAS do [SharedPreferences] os jogadores substituídos:
/// - `subbed_out_current_<sessionId>`: partida em andamento (sobrevive fechar/abrir o app).
/// - `subbed_out_by_match_<sessionId>`: IDs substituídos por partida encerrada
///   (para excluí-los da SH9 e do tempo de banco).
class SubstitutionStore {
  SubstitutionStore._();

  static const String currentKeyPrefix = 'subbed_out_current_';
  static const String byMatchKeyPrefix = 'subbed_out_by_match_';

  static String currentKey(String sessionId) => '$currentKeyPrefix$sessionId';
  static String byMatchKey(String sessionId) => '$byMatchKeyPrefix$sessionId';

  static List<SubbedOutEntry> readCurrent(
    SharedPreferences prefs,
    String sessionId,
  ) {
    final raw = prefs.getString(currentKey(sessionId));
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      return decoded
          .whereType<Map>()
          .map((e) => SubbedOutEntry.fromJson(Map<String, dynamic>.from(e)))
          .where((e) => e.playerId.isNotEmpty)
          .toList();
    } catch (_) {
      return const [];
    }
  }

  static Future<void> saveCurrent(
    String sessionId,
    List<SubbedOutEntry> entries,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      currentKey(sessionId),
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  static Future<void> clearCurrent(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(currentKey(sessionId));
  }

  static Map<String, Set<String>> readByMatch(
    SharedPreferences prefs,
    String sessionId,
  ) {
    final raw = prefs.getString(byMatchKey(sessionId));
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map) return {};
      final result = <String, Set<String>>{};
      decoded.forEach((key, value) {
        if (value is List) {
          final ids = value
              .map((e) => e.toString())
              .where((s) => s.isNotEmpty)
              .toSet();
          if (ids.isNotEmpty) {
            result[key.toString()] = ids;
          }
        }
      });
      return result;
    } catch (_) {
      return {};
    }
  }

  static Future<Map<String, Set<String>>> recordMatchSubbedOut(
    String sessionId,
    String matchId,
    Set<String> playerIds,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final map = readByMatch(prefs, sessionId);
    if (playerIds.isNotEmpty) {
      map[matchId] = {...?map[matchId], ...playerIds};
      await prefs.setString(
        byMatchKey(sessionId),
        jsonEncode(map.map((k, v) => MapEntry(k, v.toList()))),
      );
    }
    return map;
  }
}
