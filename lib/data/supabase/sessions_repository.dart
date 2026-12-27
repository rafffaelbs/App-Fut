import 'dart:async';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'cache_store.dart';
import '../../models/session_model.dart';
import '../../domain/repositories/sessions_repository.dart';
import '../../utils/startup_timer_log.dart';

/// Repository for sessions ("peladas") integrated with Supabase PostgreSQL.
class SupabaseSessionsRepository implements SessionsRepository {
  final SupabaseClient _client;
  final CacheStore _cache;

  SupabaseSessionsRepository({SupabaseClient? client, CacheStore? cache})
      : _client = client ?? supabase,
        _cache = cache ?? CacheStore();

  static const Duration _netTimeout = Duration(seconds: 8);
  static const Duration _groupMemoryTtl = Duration(seconds: 20);
  final Map<String, ({DateTime at, List<Map<String, dynamic>> raw})>
      _groupSessionsMemory = {};
  final Map<String, Future<List<SessionModel>>> _groupSessionsInFlight = {};
  int _groupSessionsGeneration = 0;

  void _invalidateGroupSessions() {
    _groupSessionsGeneration++;
    _groupSessionsMemory.clear();
    _groupSessionsInFlight.clear();
  }

  /// Última versão conhecida da pelada, SEM rede. É o que a tela da partida
  /// usa pra abrir na hora (limite de vitórias, duração, modo de sorteio).
  Future<SessionModel?> getCachedSession(String sessionId) async {
    final cached = await _cache.read('session:$sessionId');
    final v = cached?.value;
    if (v is Map) return SessionModel.fromMap(Map<String, dynamic>.from(v));
    return null;
  }

  Future<void> _cacheRow(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    await _cache.write('session:$id', row);
  }

  /// Returns a specific session by its id, or null if it doesn't exist.
  Future<SessionModel?> getSessionById(String sessionId) async {
    try {
      final response = await _client
          .from('sessions')
          .select()
          .eq('id', sessionId)
          .maybeSingle()
          .timeout(_netTimeout);

      if (response == null) return null;
      final row = Map<String, dynamic>.from(response);
      await _cacheRow(row);
      return SessionModel.fromMap(row);
    } catch (_) {
      // Sem rede / rede ruim: usa a última versão salva.
      return getCachedSession(sessionId);
    }
  }

  /// Returns the sessions of a given season.
  Future<List<SessionModel>> getSessionsBySeason(String seasonId) async {
    final response = await _client
        .from('sessions')
        .select()
        .eq('season_id', seasonId)
        .order('timestamp', ascending: false);

    return (response as List)
        .whereType<Map>()
        .map((item) => SessionModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  /// Returns the sessions of a group, directly via sessions.group_id.
  /// (Previously fetched via seasons!inner(group_id) -- an INNER JOIN that
  /// dropped any session without a season_id, hiding old/imported sessions
  /// that never had a season linked.)
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async {
    final hit = _groupSessionsMemory[groupId];
    if (hit != null && DateTime.now().difference(hit.at) < _groupMemoryTtl) {
      StartupTimerLog.record(
        '[startup] sessions.memHit($groupId) count=${hit.raw.length}',
      );
      return hit.raw.map(SessionModel.fromMap).toList();
    }
    final running = _groupSessionsInFlight[groupId];
    if (running != null) {
      StartupTimerLog.record('[startup] sessions.inFlightReuse($groupId)');
      return running;
    }

    final generation = _groupSessionsGeneration;
    late final Future<List<SessionModel>> future;
    future = _fetchSessionsByGroup(groupId, generation).whenComplete(() {
      if (identical(_groupSessionsInFlight[groupId], future)) {
        _groupSessionsInFlight.remove(groupId);
      }
    });
    _groupSessionsInFlight[groupId] = future;
    return future;
  }

  Future<List<SessionModel>> _fetchSessionsByGroup(
      String groupId, int generation) async {
    final listKey = 'sessions:group:$groupId';
    try {
      final swNet = Stopwatch()..start();
      final response = await _client
          .from('sessions')
          .select()
          .eq('group_id', groupId)
          .order('session_date', ascending: false)
          .timeout(_netTimeout);
      StartupTimerLog.record(
        '[startup] sessions.net fim: ${swNet.elapsedMilliseconds}ms',
      );

      final rows = (response as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();

      if (generation == _groupSessionsGeneration) {
        _groupSessionsMemory[groupId] = (at: DateTime.now(), raw: rows);
      }

      final swList = Stopwatch()..start();
      await _cache.write(listKey, rows);
      StartupTimerLog.record(
        '[startup] sessions.cacheList fim: ${swList.elapsedMilliseconds}ms',
      );

      // Só regrava cache:session:<id> se a pelada for nova ou tiver mudado,
      // evitando reescrever o arquivo inteiro do SharedPreferences 36 vezes.
      final swRows = Stopwatch()..start();
      int written = 0;
      for (final r in rows) {
        final id = r['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final cached = await _cache.read('session:$id');
        if (cached == null || jsonEncode(cached.value) != jsonEncode(r)) {
          await _cacheRow(r);
          written++;
        }
      }
      StartupTimerLog.record(
        '[startup] sessions.cacheRows fim: ${swRows.elapsedMilliseconds}ms (written=$written/${rows.length})',
      );

      return rows.map(SessionModel.fromMap).toList();
    } catch (e) {
      StartupTimerLog.record('[startup] sessions.fallbackCache ($e)');
      final cached = await _cache.read(listKey);
      if (cached != null) {
        return cached.asMapList().map(SessionModel.fromMap).toList();
      }
      rethrow;
    }
  }

  /// Creates a new session linked to a season.
  Future<SessionModel> createSession(SessionModel session) async {
    _invalidateGroupSessions();
    final response = await _client
        .from('sessions')
        .insert(session.toMap(includeId: true))
        .select()
        .single();

    final row = Map<String, dynamic>.from(response);
    await _cacheRow(row);
    _invalidateGroupSessions();
    return SessionModel.fromMap(row);
  }

  /// Updates the status, title, or settings of a session.
  Future<SessionModel> updateSession(SessionModel session) async {
    _invalidateGroupSessions();
    final response = await _client
        .from('sessions')
        .update(session.toMap(includeId: false))
        .eq('id', session.id)
        .select()
        .single();

    // Atualiza o cache NA HORA: era aqui que a tela da partida ficava com o
    // limite de vitórias / duração antigos depois de editar a pelada.
    final row = Map<String, dynamic>.from(response);
    await _cacheRow(row);
    _invalidateGroupSessions();
    return SessionModel.fromMap(row);
  }

  /// Incrementally persists the "live" state of a session that is still
  /// rolando -- placar, cronômetro e streaks -- direto nas colunas
  /// correspondentes de `sessions` (is_running, seconds_played, score_red,
  /// score_white, red_streak, white_streak, is_overtime, started_at).
  ///
  /// This intentionally bypasses `SessionModel`/`updateSession` (which
  /// don't carry these runtime fields) and writes only the columns given,
  /// so it's safe to call frequently (debounced) without touching title,
  /// win_limit, etc.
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
    final Map<String, dynamic> data = {
      if (isRunning != null) 'is_running': isRunning,
      if (secondsPlayed != null) 'seconds_played': secondsPlayed,
      if (scoreRed != null) 'score_red': scoreRed,
      if (scoreWhite != null) 'score_white': scoreWhite,
      if (redStreak != null) 'red_streak': redStreak,
      if (whiteStreak != null) 'white_streak': whiteStreak,
      if (isOvertime != null) 'is_overtime': isOvertime,
      if (startedAt != null) 'started_at': startedAt.toIso8601String(),
      if (status != null) 'status': status,
    };
    if (data.isEmpty) return;
    _invalidateGroupSessions();
    await _client.from('sessions').update(data).eq('id', sessionId);
    _invalidateGroupSessions();
  }

  /// Marks a session as finished.
  Future<void> finalizeSession(String sessionId) async {
    _invalidateGroupSessions();
    await _client
        .from('sessions')
        .update({'status': SessionModel.statusFinished})
        .eq('id', sessionId);
    _invalidateGroupSessions();
  }

  /// Deletes a session and its matches in cascade.
  Future<void> deleteSession(String sessionId) async {
    _invalidateGroupSessions();
    await _client.from('sessions').delete().eq('id', sessionId);
    _invalidateGroupSessions();
  }

  @override
  Future<Map<String, dynamic>?> getRuntimeState(String sessionId) async {
    final response = await _client
        .from('sessions')
        .select(
            'seconds_played,is_running,score_red,score_white,red_streak,white_streak,is_overtime,started_at')
        .eq('id', sessionId)
        .maybeSingle();
    return response != null ? Map<String, dynamic>.from(response) : null;
  }
}
