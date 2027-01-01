import 'dart:async';
import 'dart:convert';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'cache_store.dart';
import 'supabase_setup_outbox.dart';
import '../../models/session_model.dart';
import '../../domain/repositories/action_logs_repository.dart';
import '../../domain/repositories/sessions_repository.dart';
import '../../services/offline_cooldown.dart';

/// Repository for sessions ("peladas") integrated with Supabase PostgreSQL.
class SupabaseSessionsRepository implements SessionsRepository {
  final SupabaseClient _client;
  final CacheStore _cache;

  final SupabaseSetupOutbox? _setupOutbox;
  final ActionLogsRepository? _logs;

  SupabaseSessionsRepository({
    SupabaseClient? client,
    CacheStore? cache,
    SupabaseSetupOutbox? setupOutbox,
    ActionLogsRepository? logsRepo,
  })  : _setupOutbox = setupOutbox,
        _logs = logsRepo,
        _client = client ?? supabase,
        _cache = cache ?? CacheStore();

  /// Peladas criadas offline do grupo que ainda não subiram (linhas cruas).
  Future<List<Map<String, dynamic>>> _pendingSessionRows(
      {String? groupId, String? sessionId}) async {
    if (_setupOutbox == null) return [];
    try {
      final jobs = await SupabaseSetupOutbox.readAll();
      return jobs
          .where((j) => j['kind'] == setupKindCreateSession)
          .map((j) => Map<String, dynamic>.from(j['payload'] as Map))
          .where((r) =>
              (groupId == null || r['group_id']?.toString() == groupId) &&
              (sessionId == null || r['id']?.toString() == sessionId))
          .toList();
    } catch (_) {
      return [];
    }
  }

  List<Map<String, dynamic>> _mergePending(
      List<Map<String, dynamic>> rows, List<Map<String, dynamic>> pending) {
    if (pending.isEmpty) return rows;
    final ids = rows.map((r) => r['id']?.toString()).toSet();
    final extra = pending.where((r) => !ids.contains(r['id']?.toString()));
    return [...extra, ...rows];
  }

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
  @override
  Future<SessionModel?> getCachedSession(String sessionId) async {
    final cached = await _cache.read('session:$sessionId');
    final v = cached?.value;
    if (v is Map) return SessionModel.fromMap(Map<String, dynamic>.from(v));
    return null;
  }

  /// Lê imediatamente o cache local das peladas do grupo (sem rede), juntando
  /// eventuais peladas criadas offline que ainda estão na fila.
  @override
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId) async {
    final cached = await _cache.read('sessions:group:$groupId');
    if (cached != null) {
      final rows = _mergePending(
        cached.asMapList(),
        await _pendingSessionRows(groupId: groupId),
      );
      return rows.map(SessionModel.fromMap).toList();
    }
    final pending = await _pendingSessionRows(groupId: groupId);
    if (pending.isNotEmpty) {
      return pending.map(SessionModel.fromMap).toList();
    }
    return null;
  }

  Future<void> _cacheRow(Map<String, dynamic> row) async {
    final id = row['id']?.toString();
    if (id == null || id.isEmpty) return;
    await _cache.write('session:$id', row);
  }

  /// Returns a specific session by its id, or null if it doesn't exist.
  @override
  Future<SessionModel?> getSessionById(String sessionId) async {
    if (OfflineCooldown.isOffline) {
      final cached = await getCachedSession(sessionId);
      if (cached != null) return cached;
      final pending = await _pendingSessionRows(sessionId: sessionId);
      if (pending.isNotEmpty) return SessionModel.fromMap(pending.first);
      return null;
    }
    try {
      final response = await _client
          .from('sessions')
          .select()
          .eq('id', sessionId)
          .maybeSingle()
          .timeout(_netTimeout);

      OfflineCooldown.markOnline();
      if (response == null) {
        // Pelada criada offline que ainda não subiu: o servidor não a conhece.
        final pending = await _pendingSessionRows(sessionId: sessionId);
        if (pending.isNotEmpty) return SessionModel.fromMap(pending.first);
        return null;
      }
      final row = Map<String, dynamic>.from(response);
      await _cacheRow(row);
      return SessionModel.fromMap(row);
    } catch (e) {
      OfflineCooldown.recordError(e);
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
      return hit.raw.map(SessionModel.fromMap).toList();
    }
    final running = _groupSessionsInFlight[groupId];
    if (running != null) {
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
    if (OfflineCooldown.isOffline) {
      final cached = await _cache.read(listKey);
      if (cached != null) {
        return cached.asMapList().map(SessionModel.fromMap).toList();
      }
    }
    try {
      final response = await _client
          .from('sessions')
          .select()
          .eq('group_id', groupId)
          .order('session_date', ascending: false)
          .timeout(_netTimeout);

      OfflineCooldown.markOnline();
      final rows = _mergePending(
        (response as List)
            .whereType<Map>()
            .map((item) => Map<String, dynamic>.from(item))
            .toList(),
        await _pendingSessionRows(groupId: groupId),
      );

      if (generation == _groupSessionsGeneration) {
        _groupSessionsMemory[groupId] = (at: DateTime.now(), raw: rows);
      }

      await _cache.write(listKey, rows);

      // Só regrava cache:session:<id> se a pelada for nova ou tiver mudado,
      // evitando reescrever o arquivo inteiro do SharedPreferences 36 vezes.
      for (final r in rows) {
        final id = r['id']?.toString();
        if (id == null || id.isEmpty) continue;
        final cached = await _cache.read('session:$id');
        if (cached == null || jsonEncode(cached.value) != jsonEncode(r)) {
          await _cacheRow(r);
        }
      }

      return rows.map(SessionModel.fromMap).toList();
    } catch (e) {
      OfflineCooldown.recordError(e);
      final cached = await _cache.read(listKey);
      if (cached != null) {
        return cached.asMapList().map(SessionModel.fromMap).toList();
      }
      rethrow;
    }
  }

  /// Creates a new session linked to a season.
  ///
  /// Sem internet, guarda a pelada na fila (`pending_setup_v1`), já a coloca no
  /// cache local e devolve normalmente: ela aparece na lista e abre como
  /// qualquer outra. Sobe sozinha quando a internet voltar.
  @override
  Future<SessionModel> createSession(SessionModel session) async {
    _invalidateGroupSessions();
    final setup = _setupOutbox;
    if (setup != null && OfflineCooldown.isOffline) {
      return _createSessionOffline(setup, session);
    }
    try {
      final response = await _client
          .from('sessions')
          .insert(session.toMap(includeId: true))
          .select()
          .single()
          .timeout(const Duration(seconds: 15));

      final row = Map<String, dynamic>.from(response);
      await _cacheRow(row);
      _invalidateGroupSessions();
      final created = SessionModel.fromMap(row);
      await _logs?.log(
        groupId: created.groupId,
        action: ActionLogsRepository.actionSessionCreate,
        details: {
          'session_id': created.id,
          'title': created.title,
          'date': created.sessionDate.toIso8601String().split('T').first,
        },
      );
      return created;
    } catch (e) {
      if (setup != null && OfflineCooldown.isNetworkError(e)) {
        OfflineCooldown.recordError(e);
        return _createSessionOffline(setup, session);
      }
      rethrow;
    }
  }

  Future<SessionModel> _createSessionOffline(
      SupabaseSetupOutbox setup, SessionModel session) async {
    final row = session.toMap(includeId: true);
    await setup.enqueue(
      kind: setupKindCreateSession,
      groupId: session.groupId,
      payload: row,
    );
    await _cacheRow(row);
    final listKey = 'sessions:group:${session.groupId}';
    final cached = await _cache.read(listKey);
    final rows = cached?.asMapList() ?? <Map<String, dynamic>>[];
    if (!rows.any((r) => r['id']?.toString() == row['id']?.toString())) {
      rows.insert(0, row);
      await _cache.write(listKey, rows);
    }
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
    final updated = SessionModel.fromMap(row);
    await _logs?.log(
      groupId: updated.groupId,
      action: ActionLogsRepository.actionSessionUpdate,
      details: {
        'session_id': updated.id,
        'title': updated.title,
        'date': updated.sessionDate.toIso8601String().split('T').first,
      },
    );
    return updated;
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
    Map<String, dynamic>? existing;
    try {
      final row = await _client
          .from('sessions')
          .select('group_id, title, session_date')
          .eq('id', sessionId)
          .maybeSingle();
      if (row != null) existing = Map<String, dynamic>.from(row);
    } catch (_) {}

    await _client.from('sessions').delete().eq('id', sessionId);
    _invalidateGroupSessions();

    final gid = existing?['group_id']?.toString();
    if (gid != null && gid.isNotEmpty) {
      await _logs?.log(
        groupId: gid,
        action: ActionLogsRepository.actionSessionDelete,
        details: {
          'session_id': sessionId,
          if (existing?['title'] != null) 'title': existing!['title'],
          if (existing?['session_date'] != null)
            'date': existing!['session_date'].toString().split('T').first,
        },
      );
    }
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

  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  ) async {
    await _client
        .from('sessions')
        .update({'live_extras': liveExtras})
        .eq('id', sessionId);
  }

  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async {
    final response = await _client
        .from('sessions')
        .select('live_extras')
        .eq('id', sessionId)
        .maybeSingle();
    if (response == null) return null;
    final raw = response['live_extras'];
    return raw is Map ? Map<String, dynamic>.from(raw) : null;
  }
}
