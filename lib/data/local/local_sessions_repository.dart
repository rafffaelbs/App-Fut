import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/sessions_repository.dart';
import '../../models/session_model.dart';
import 'app_database.dart';

/// Repositório local (SQLite/drift) para a tabela `sessions`.
class LocalSessionsRepository implements SessionsRepository {
  final AppDatabase _db;
  final Uuid _uuid;

  LocalSessionsRepository(this._db, {Uuid? uuid}) : _uuid = uuid ?? const Uuid();

  static String _formatSessionDate(DateTime date) =>
      date.toIso8601String().split('T').first;

  static SessionModel _fromRow(SessionRow row) {
    return SessionModel(
      id: row.id,
      groupId: row.groupId,
      seasonId: row.seasonId,
      title: row.title,
      sessionDate: DateTime.tryParse(row.sessionDate) ?? DateTime.now(),
      status: row.status ?? SessionModel.statusFinished,
      durationMinutes: row.matchDurationMinutes,
      winLimit: row.winLimit,
      playerCount: row.playerCount ?? 5,
      streakAction: row.streakAction ?? 'split',
      draftMode: row.draftMode ?? false,
    );
  }

  @override
  Future<SessionModel?> getCachedSession(String sessionId) =>
      getSessionById(sessionId);

  @override
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId) =>
      getSessionsByGroup(groupId);

  @override
  Future<SessionModel?> getSessionById(String sessionId) async {
    final row = await (_db.select(_db.sessions)
          ..where((t) => t.id.equals(sessionId)))
        .getSingleOrNull();
    return row != null ? _fromRow(row) : null;
  }

  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async {
    final rows = await (_db.select(_db.sessions)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.desc(t.sessionDate)]))
        .get();
    return rows.map(_fromRow).toList();
  }

  @override
  Future<SessionModel> createSession(SessionModel session) async {
    final id = session.id.isNotEmpty ? session.id : _uuid.v4();

    await _db.into(_db.sessions).insert(
          SessionsCompanion.insert(
            id: id,
            groupId: session.groupId,
            seasonId: Value(session.seasonId),
            title: session.title,
            sessionDate: _formatSessionDate(session.sessionDate),
            status: Value(session.status),
            matchDurationMinutes: Value(session.durationMinutes),
            winLimit: Value(session.winLimit),
            playerCount: Value(session.playerCount),
            streakAction: Value(session.streakAction),
            draftMode: Value(session.draftMode),
          ),
        );

    final row = await (_db.select(_db.sessions)..where((t) => t.id.equals(id)))
        .getSingle();
    return _fromRow(row);
  }

  @override
  Future<SessionModel> updateSession(SessionModel session) async {
    final updatedCount = await (_db.update(_db.sessions)
          ..where((t) => t.id.equals(session.id)))
        .write(
      SessionsCompanion(
        groupId: Value(session.groupId),
        seasonId: Value(session.seasonId),
        title: Value(session.title),
        sessionDate: Value(_formatSessionDate(session.sessionDate)),
        status: Value(session.status),
        matchDurationMinutes: Value(session.durationMinutes),
        winLimit: Value(session.winLimit),
        playerCount: Value(session.playerCount),
        streakAction: Value(session.streakAction),
        draftMode: Value(session.draftMode),
      ),
    );

    if (updatedCount == 0) {
      throw Exception('Pelada não encontrada');
    }

    final row = await (_db.select(_db.sessions)
          ..where((t) => t.id.equals(session.id)))
        .getSingle();
    return _fromRow(row);
  }

  @override
  Future<void> updateRuntimeState(
    String sessionId, {
    bool? isRunning,
    int? secondsPlayed,
    int? scoreRed,
    int? scoreWhite,
    int? redStreak,
    int? whiteStreak,
    bool? isOvertime,
    DateTime? startedAt,
    String? status,
  }) async {
    if (isRunning == null &&
        secondsPlayed == null &&
        scoreRed == null &&
        scoreWhite == null &&
        redStreak == null &&
        whiteStreak == null &&
        isOvertime == null &&
        startedAt == null &&
        status == null) {
      return;
    }

    await (_db.update(_db.sessions)..where((t) => t.id.equals(sessionId)))
        .write(
      SessionsCompanion(
        isRunning: isRunning != null ? Value(isRunning) : const Value.absent(),
        secondsPlayed:
            secondsPlayed != null ? Value(secondsPlayed) : const Value.absent(),
        scoreRed: scoreRed != null ? Value(scoreRed) : const Value.absent(),
        scoreWhite:
            scoreWhite != null ? Value(scoreWhite) : const Value.absent(),
        redStreak: redStreak != null ? Value(redStreak) : const Value.absent(),
        whiteStreak:
            whiteStreak != null ? Value(whiteStreak) : const Value.absent(),
        isOvertime:
            isOvertime != null ? Value(isOvertime) : const Value.absent(),
        startedAt: startedAt != null
            ? Value(startedAt.toIso8601String())
            : const Value.absent(),
        status: status != null ? Value(status) : const Value.absent(),
      ),
    );
  }

  @override
  Future<void> deleteSession(String sessionId) async {
    await (_db.delete(_db.sessions)..where((t) => t.id.equals(sessionId))).go();
  }

  @override
  Future<Map<String, dynamic>?> getRuntimeState(String sessionId) async {
    final row = await (_db.select(_db.sessions)
          ..where((t) => t.id.equals(sessionId)))
        .getSingleOrNull();
    if (row == null) return null;

    return <String, dynamic>{
      'seconds_played': row.secondsPlayed,
      'is_running': row.isRunning,
      'score_red': row.scoreRed,
      'score_white': row.scoreWhite,
      'red_streak': row.redStreak,
      'white_streak': row.whiteStreak,
      'is_overtime': row.isOvertime,
      'started_at': row.startedAt,
    };
  }

  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  ) async {
    // Peladex offline não usa live_extras na nuvem.
  }

  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async => null;
}
