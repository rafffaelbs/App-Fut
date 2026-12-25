import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/session_arrivals_repository.dart';
import 'app_database.dart';

/// Implementação local (SQLite/drift) de [SessionArrivalsRepository].
class LocalSessionArrivalsRepository implements SessionArrivalsRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  LocalSessionArrivalsRepository(
    this._db, {
    Uuid? uuid,
  }) : _uuid = uuid ?? const Uuid();

  Map<String, dynamic> _rowToMap(SessionArrivalRow row) {
    return {
      'id': row.id,
      'session_id': row.sessionId,
      'player_id': row.playerId,
      'arrival_order': row.arrivalOrder,
      'desistiu': row.desistiu,
      'team': row.team,
      'is_goalkeeper': row.isGoalkeeper,
      'updated_at': row.updatedAt,
    };
  }

  @override
  Future<List<Map<String, dynamic>>> getArrivals(String sessionId) async {
    final rows = await (_db.select(_db.sessionArrivals)
          ..where((t) => t.sessionId.equals(sessionId))
          ..orderBy([(t) => OrderingTerm.asc(t.arrivalOrder)]))
        .get();
    return rows.map(_rowToMap).toList();
  }

  @override
  Future<Map<String, List<String>>> getPlayerIdsBySessions(
    List<String> sessionIds,
  ) async {
    if (sessionIds.isEmpty) return {};

    final rows = await (_db.select(_db.sessionArrivals)
          ..where((t) => t.sessionId.isIn(sessionIds))
          ..orderBy([(t) => OrderingTerm.asc(t.arrivalOrder)]))
        .get();

    final result = <String, List<String>>{};
    for (final row in rows) {
      if (row.desistiu) continue;
      result.putIfAbsent(row.sessionId, () => []).add(row.playerId);
    }
    return result;
  }

  @override
  Future<void> replaceArrivals(
    String sessionId,
    List<Map<String, dynamic>> players,
  ) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();

    await _db.transaction(() async {
      await (_db.delete(_db.sessionArrivals)
            ..where((t) => t.sessionId.equals(sessionId)))
          .go();

      if (players.isEmpty) return;

      final companions = <SessionArrivalsCompanion>[];
      for (int i = 0; i < players.length; i++) {
        final p = players[i];
        final playerId = p['id']?.toString();
        if (playerId == null || playerId.isEmpty) continue;

        final rawTeam = p['team'];
        final rawIsGk = p['is_goalkeeper'];

        companions.add(
          SessionArrivalsCompanion.insert(
            id: _uuid.v4(),
            sessionId: sessionId,
            playerId: playerId,
            arrivalOrder: Value(i),
            desistiu: Value(p['desistiu'] == true),
            team: rawTeam != null
                ? Value(rawTeam.toString())
                : const Value.absent(),
            isGoalkeeper: rawIsGk != null
                ? Value(rawIsGk == true)
                : const Value.absent(),
            updatedAt: nowIso,
          ),
        );
      }

      if (companions.isNotEmpty) {
        await _db.batch((b) {
          b.insertAll(_db.sessionArrivals, companions);
        });
      }
    });
  }
}
