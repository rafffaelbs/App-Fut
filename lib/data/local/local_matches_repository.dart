import 'dart:convert';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/matches_repository.dart';
import '../../models/match_event_model.dart';
import '../../models/match_extras.dart';
import '../../models/match_lineup_model.dart';
import '../../models/match_model.dart';
import '../../models/player_badge_model.dart';
import '../../models/player_model.dart';
import 'app_database.dart';

/// Implementação local (SQLite/drift) de [MatchesRepository] com transações
/// atômicas para escrita, atualização parcial e remoção de partidas.
class LocalMatchesRepository implements MatchesRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  LocalMatchesRepository(
    this._db, {
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  static int? _asInt(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toInt();
    return int.tryParse(value.toString());
  }

  static double? _asDouble(dynamic value) {
    if (value == null) return null;
    if (value is num) return value.toDouble();
    return double.tryParse(value.toString());
  }

  static String _normalizeTeam(dynamic raw) {
    final normalized = (raw ?? '').toString().trim().toLowerCase();
    if (normalized == 'white' ||
        normalized == 'branco' ||
        normalized == 'team b') {
      return 'white';
    }
    return 'red';
  }

  static String? _normalizeOptionalTeam(dynamic raw) {
    if (raw == null) return null;
    final trimmed = raw.toString().trim();
    if (trimmed.isEmpty) return null;
    return _normalizeTeam(trimmed);
  }

  static String? _nonEmptyString(dynamic raw) {
    if (raw == null) return null;
    final str = raw.toString().trim();
    return str.isEmpty ? null : str;
  }

  PlayerModel _playerRowToModel(PlayerRow row) {
    Map<String, dynamic> advancedStats = const {};
    if (row.advancedStats != null && row.advancedStats!.isNotEmpty) {
      try {
        final decoded = jsonDecode(row.advancedStats!);
        if (decoded is Map) {
          advancedStats = Map<String, dynamic>.from(decoded);
        }
      } catch (_) {}
    }

    List<PlayerBadgeModel> manualBadges = const [];
    if (row.manualBadges != null && row.manualBadges!.isNotEmpty) {
      try {
        final decoded = jsonDecode(row.manualBadges!);
        if (decoded is List) {
          manualBadges = decoded
              .whereType<Map>()
              .map((m) => PlayerBadgeModel.fromMap(Map<String, dynamic>.from(m)))
              .toList();
        }
      } catch (_) {}
    }

    return PlayerModel(
      id: row.id,
      creatorId: row.creatorId,
      name: row.name,
      email: row.email,
      createdAt: DateTime.tryParse(row.createdAt),
      icon: row.icon,
      rating: row.rating,
      totalGames: row.totalGames,
      manualBadges: manualBadges,
      goalSoundUrl: row.goalSoundUrl,
      nameEffect: row.nameEffect,
      monthlyHighlight: row.monthlyHighlight,
      goldenBall: row.goldenBall,
      monthlyStarCount: row.monthlyStarCount,
      advancedStats: advancedStats,
      communityPac: row.communityPac,
      communitySho: row.communitySho,
      communityPas: row.communityPas,
      communityDri: row.communityDri,
      communityDef: row.communityDef,
      communityPhy: row.communityPhy,
      communityRatingOverride: row.communityRatingOverride,
    );
  }

  Future<List<MatchModel>> _hydrateMatches(
    List<MatchRow> matchRows, {
    required bool includePlayers,
  }) async {
    if (matchRows.isEmpty) return [];

    final matchIds = matchRows.map((m) => m.id).toList();

    final lineupRows = await (_db.select(_db.matchLineups)
          ..where((t) => t.matchId.isIn(matchIds)))
        .get();
    final eventRows = await (_db.select(_db.matchEvents)
          ..where((t) => t.matchId.isIn(matchIds)))
        .get();

    final playersById = <String, PlayerModel>{};
    if (includePlayers && lineupRows.isNotEmpty) {
      final playerIds = lineupRows.map((l) => l.playerId).toSet().toList();
      final playerRows = await (_db.select(_db.players)
            ..where((t) => t.id.isIn(playerIds)))
          .get();
      for (final p in playerRows) {
        playersById[p.id] = _playerRowToModel(p);
      }
    }

    final lineupsByMatch = <String, List<MatchLineupModel>>{};
    for (final row in lineupRows) {
      lineupsByMatch.putIfAbsent(row.matchId, () => []).add(
            MatchLineupModel(
              id: int.tryParse(row.id),
              matchId: row.matchId,
              playerId: row.playerId,
              team: row.team,
              isGoalkeeper: row.isGoalkeeper ?? false,
              rating: row.ratingSnapshot,
              player: playersById[row.playerId],
            ),
          );
    }

    final eventsByMatch = <String, List<MatchEventModel>>{};
    for (final row in eventRows) {
      eventsByMatch.putIfAbsent(row.matchId, () => []).add(
            MatchEventModel(
              id: int.tryParse(row.id),
              matchId: row.matchId,
              playerId: row.playerId,
              assistPlayerId: row.assistPlayerId,
              eventType: row.eventType,
              timestamp: row.eventTime ?? row.team,
              minute: row.eventTime,
              team: row.team,
            ),
          );
    }

    return matchRows.map((row) {
      return MatchModel(
        id: row.id,
        sessionId: row.sessionId,
        startTime: DateTime.tryParse(row.playedAt),
        teamAScore: row.scoreRed,
        teamBScore: row.scoreWhite,
        durationSeconds: row.durationSeconds,
        lineups: lineupsByMatch[row.id] ?? const [],
        events: eventsByMatch[row.id] ?? const [],
        extras: MatchExtras.decodeJsonMap(row.extras),
      );
    }).toList();
  }

  @override
  bool get lastLoadFromCache => false;

  @override
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId) async =>
      null;

  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async =>
      null;

  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(String sessionId) =>
      getMatchesBySession(sessionId);

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async {
    final rows = await (_db.select(_db.matches)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.playedAt)]))
        .get();
    return _hydrateMatches(rows, includePlayers: true);
  }

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async {
    final rows = await (_db.select(_db.matches)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.desc(t.playedAt)]))
        .get();
    return _hydrateMatches(rows, includePlayers: true);
  }

  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {
    final sessionId = match['session_id']?.toString() ?? '';
    final groupId = match['group_id']?.toString() ?? '';
    final playedAt = match['played_at']?.toString() ??
        DateTime.now().toUtc().toIso8601String();
    final durationSeconds = _asInt(match['duration_seconds']);
    final scoreRed = _asInt(match['score_red']) ?? 0;
    final scoreWhite = _asInt(match['score_white']) ?? 0;
    final rawExtras = match['extras'];
    String? encodedExtras;
    if (rawExtras is Map && rawExtras.isNotEmpty) {
      encodedExtras = jsonEncode(rawExtras);
    } else if (rawExtras is String && rawExtras.trim().isNotEmpty) {
      encodedExtras = rawExtras.trim();
    }

    await _db.transaction(() async {
      // 1. Upsert da partida (ON CONFLICT DO UPDATE preserva integridade sem disparar CASCADE)
      await _db.into(_db.matches).insertOnConflictUpdate(
            MatchesCompanion.insert(
              id: matchId,
              sessionId: sessionId,
              groupId: groupId,
              playedAt: playedAt,
              durationSeconds: durationSeconds != null
                  ? Value(durationSeconds)
                  : const Value.absent(),
              scoreRed: Value(scoreRed),
              scoreWhite: Value(scoreWhite),
              extras: encodedExtras != null
                  ? Value(encodedExtras)
                  : const Value.absent(),
            ),
          );

      // 2. Troca atômica de lineups e eventos (idempotente para retry ou reenvio)
      await (_db.delete(_db.matchLineups)
            ..where((t) => t.matchId.equals(matchId)))
          .go();
      await (_db.delete(_db.matchEvents)
            ..where((t) => t.matchId.equals(matchId)))
          .go();

      if (lineups.isNotEmpty) {
        final lineupCompanions = lineups.map((l) {
          final ratingSnapshot =
              _asDouble(l['rating_snapshot'] ?? l['rating']);
          final totalGamesSnapshot = _asInt(l['total_games_snapshot']);
          return MatchLineupsCompanion.insert(
            id: _uuid.v4(),
            matchId: matchId,
            playerId: l['player_id']?.toString() ?? '',
            team: _normalizeTeam(l['team']),
            isGoalkeeper: l['is_goalkeeper'] != null
                ? Value(l['is_goalkeeper'] == true)
                : const Value(false),
            ratingSnapshot: ratingSnapshot != null
                ? Value(ratingSnapshot)
                : const Value.absent(),
            totalGamesSnapshot: totalGamesSnapshot != null
                ? Value(totalGamesSnapshot)
                : const Value.absent(),
          );
        }).toList();

        await _db.batch((b) {
          b.insertAll(_db.matchLineups, lineupCompanions);
        });
      }

      if (events.isNotEmpty) {
        final eventCompanions = events.map((ev) {
          final assistId = _nonEmptyString(ev['assist_player_id']);
          final team = _normalizeOptionalTeam(ev['team']);
          final eventTime = _nonEmptyString(
            ev['event_time'] ?? ev['minute'] ?? ev['timestamp'],
          );
          return MatchEventsCompanion.insert(
            id: _uuid.v4(),
            matchId: matchId,
            eventType: ev['event_type']?.toString() ?? '',
            playerId: ev['player_id']?.toString() ?? '',
            assistPlayerId: assistId != null
                ? Value(assistId)
                : const Value.absent(),
            team: team != null ? Value(team) : const Value.absent(),
            eventTime:
                eventTime != null ? Value(eventTime) : const Value.absent(),
          );
        }).toList();

        await _db.batch((b) {
          b.insertAll(_db.matchEvents, eventCompanions);
        });
      }
    });
  }

  @override
  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,
    List<MatchLineupModel>? lineups,
  }) async {
    return _db.transaction(() async {
      final updatedCount = await (_db.update(_db.matches)
            ..where((t) => t.id.equals(matchId)))
          .write(
        MatchesCompanion(
          scoreRed: Value(teamAScore),
          scoreWhite: Value(teamBScore),
        ),
      );
      if (updatedCount == 0) {
        throw StateError('Partida não encontrada: $matchId');
      }

      if (lineups != null) {
        await (_db.delete(_db.matchLineups)
              ..where((t) => t.matchId.equals(matchId)))
            .go();

        final validLineups = lineups.where((l) => l.playerId.isNotEmpty);
        final lineupCompanions = validLineups.map((l) {
          return MatchLineupsCompanion.insert(
            id: _uuid.v4(),
            matchId: matchId,
            playerId: l.playerId,
            team: l.isTeamA ? 'red' : 'white',
            isGoalkeeper: Value(l.isGoalkeeper),
            ratingSnapshot: l.rating != null
                ? Value(l.rating)
                : const Value.absent(),
          );
        }).toList();

        if (lineupCompanions.isNotEmpty) {
          await _db.batch((b) {
            b.insertAll(_db.matchLineups, lineupCompanions);
          });
        }
      }

      await (_db.delete(_db.matchEvents)
            ..where((t) => t.matchId.equals(matchId)))
          .go();

      if (events.isNotEmpty) {
        final eventCompanions = events.map((ev) {
          final assistId = _nonEmptyString(ev.assistPlayerId);
          final team = _normalizeTeam(ev.team ?? 'red');
          final eventTime = _nonEmptyString(ev.minute ?? ev.timestamp);
          return MatchEventsCompanion.insert(
            id: _uuid.v4(),
            matchId: matchId,
            eventType: ev.eventType,
            playerId: ev.playerId,
            assistPlayerId: assistId != null
                ? Value(assistId)
                : const Value.absent(),
            team: Value(team),
            eventTime:
                eventTime != null ? Value(eventTime) : const Value.absent(),
          );
        }).toList();

        await _db.batch((b) {
          b.insertAll(_db.matchEvents, eventCompanions);
        });
      }

      final matchRow = await (_db.select(_db.matches)
            ..where((t) => t.id.equals(matchId)))
          .getSingle();
      final hydrated = await _hydrateMatches([matchRow], includePlayers: true);
      return hydrated.single;
    });
  }

  @override
  Future<void> deleteMatch(String matchId) async {
    await _db.transaction(() async {
      await (_db.delete(_db.matchEvents)
            ..where((t) => t.matchId.equals(matchId)))
          .go();
      await (_db.delete(_db.matchLineups)
            ..where((t) => t.matchId.equals(matchId)))
          .go();
      await (_db.delete(_db.matches)..where((t) => t.id.equals(matchId))).go();
    });
  }
}
