import 'package:drift/drift.dart';

import '../../domain/repositories/match_history_store.dart';
import 'app_database.dart';

/// Implementação SQLite (drift) de [MatchHistoryStore] derivada das tabelas
/// `matches`, `match_lineups`, `match_events` e `players`.
///
/// Somente leitura: `appendToSession` não faz nada porque os dados já vêm
/// das tabelas SQLite.
class LocalMatchHistoryStore implements MatchHistoryStore {
  LocalMatchHistoryStore(this._db);

  final AppDatabase _db;

  @override
  Future<bool> hasSession(String sessionId) async {
    final existing = await (_db.select(_db.matches)
          ..where((t) => t.sessionId.equals(sessionId))
          ..limit(1))
        .getSingleOrNull();
    return existing != null;
  }

  @override
  Future<List<Map<String, dynamic>>> readSession(String sessionId) async {
    final matchRows = await (_db.select(_db.matches)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([
            (t) => OrderingTerm.asc(t.playedAt),
            (t) => OrderingTerm.asc(t.id),
          ]))
        .get();

    if (matchRows.isEmpty) {
      return [];
    }

    final matchIds = matchRows.map((m) => m.id).toList();

    final lineupRows = await (_db.select(_db.matchLineups)
          ..where((t) => t.matchId.isIn(matchIds)))
        .get();

    final eventRows = await (_db.select(_db.matchEvents)
          ..where((t) => t.matchId.isIn(matchIds)))
        .get();

    final playerIds = <String>{
      for (final l in lineupRows) l.playerId,
      for (final e in eventRows) e.playerId,
      for (final e in eventRows)
        if (e.assistPlayerId != null && e.assistPlayerId!.isNotEmpty)
          e.assistPlayerId!,
    };

    final Map<String, PlayerRow> playersById = {};
    if (playerIds.isNotEmpty) {
      final playerRows = await (_db.select(_db.players)
            ..where((t) => t.id.isIn(playerIds)))
          .get();
      for (final p in playerRows) {
        playersById[p.id] = p;
      }
    }

    final Map<String, List<MatchLineupRow>> lineupsByMatch = {};
    for (final l in lineupRows) {
      lineupsByMatch.putIfAbsent(l.matchId, () => []).add(l);
    }

    final Map<String, List<MatchEventRow>> eventsByMatch = {};
    for (final e in eventRows) {
      eventsByMatch.putIfAbsent(e.matchId, () => []).add(e);
    }

    Map<String, dynamic> playerMap(String playerId) {
      final player = playersById[playerId];
      return <String, dynamic>{
        'id': playerId,
        'name': player?.name ?? playerId,
        'icon': player?.icon,
      };
    }

    String playerName(String playerId) {
      return playersById[playerId]?.name ?? playerId;
    }

    String displayTeam(String? team) {
      if (team == 'red') return 'Vermelho';
      if (team == 'white') return 'Branco';
      return team ?? '';
    }

    return matchRows.map((match) {
      final lineups = lineupsByMatch[match.id] ?? const <MatchLineupRow>[];
      final events = eventsByMatch[match.id] ?? const <MatchEventRow>[];

      final redPlayers = <Map<String, dynamic>>[];
      final whitePlayers = <Map<String, dynamic>>[];
      Map<String, dynamic>? gkRed;
      Map<String, dynamic>? gkWhite;

      for (final lineup in lineups) {
        final isGk = lineup.isGoalkeeper == true;
        final pMap = playerMap(lineup.playerId);
        if (lineup.team == 'red') {
          if (isGk) {
            gkRed ??= pMap;
          } else {
            redPlayers.add(pMap);
          }
        } else if (lineup.team == 'white') {
          if (isGk) {
            gkWhite ??= pMap;
          } else {
            whitePlayers.add(pMap);
          }
        }
      }

      final eventMaps = events.map((ev) {
        final assistId = ev.assistPlayerId ?? '';
        return <String, dynamic>{
          'type': ev.eventType,
          'playerId': ev.playerId,
          'player': playerName(ev.playerId),
          'assistId': assistId,
          'assist': assistId.isNotEmpty ? playerName(assistId) : '',
          'team': displayTeam(ev.team),
          'time': ev.eventTime ?? '',
        };
      }).toList();

      return <String, dynamic>{
        'id': match.id,
        'match_id': match.id,
        'date': match.playedAt,
        'match_duration': _formatDuration(match.durationSeconds ?? 0),
        'scoreRed': match.scoreRed,
        'scoreWhite': match.scoreWhite,
        'events': eventMaps,
        'players': <String, dynamic>{
          'red': redPlayers,
          'white': whitePlayers,
          'gk_red': gkRed,
          'gk_white': gkWhite,
        },
      };
    }).toList();
  }

  @override
  Future<void> appendToSession(
    String sessionId,
    Map<String, dynamic> record,
  ) async {
    // No-op: o histórico local no app público é derivado diretamente das
    // tabelas SQLite.
  }

  @override
  Future<void> removeFromSession(String sessionId, String matchId) async {
    // No-op: o histórico local no app público é derivado diretamente das
    // tabelas SQLite.
  }

  static String _formatDuration(int totalSeconds) {
    final safeSeconds = totalSeconds < 0 ? 0 : totalSeconds;
    final min = safeSeconds ~/ 60;
    final sec = safeSeconds % 60;
    return '${min.toString().padLeft(2, '0')}:${sec.toString().padLeft(2, '0')}';
  }
}
