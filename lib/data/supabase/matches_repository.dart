import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'supabase_config.dart';
import 'cache_store.dart';
import '../../models/match_model.dart';
import '../../models/match_lineup_model.dart';
import '../../models/match_event_model.dart';
import '../../models/rating_history_model.dart';
import 'supabase_match_outbox.dart';
import '../../domain/repositories/action_logs_repository.dart';
import '../../domain/repositories/matches_repository.dart';
import '../../services/offline_cooldown.dart';

class SupabaseMatchesRepository implements MatchesRepository {
  final SupabaseClient _client;
  final CacheStore _cache;
  final ActionLogsRepository? _logs;
  final Set<String> _loggedMatchCreates = {};
  static const _uuid = Uuid();

  SupabaseMatchesRepository({
    SupabaseClient? client,
    CacheStore? cache,
    ActionLogsRepository? logsRepo,
  })  : _client = client ?? supabase,
        _cache = cache ?? CacheStore(),
        _logs = logsRepo;

  static const Duration _netTimeout = Duration(seconds: 8);
  bool _lastLoadFromCache = false;

  @override
  bool get lastLoadFromCache => _lastLoadFromCache;

  // --- Memória curta do histórico do grupo -------------------------------
  // Ao entrar no grupo, várias partes do app pedem "todas as partidas" quase
  // ao mesmo tempo (carga inicial, Início, Estatísticas...). Antes cada uma
  // baixava tudo de novo. Agora: pedidos simultâneos dividem uma só busca, e
  // o resultado fica guardado por poucos segundos. Qualquer escrita de
  // partida apaga essa memória, então nada fica desatualizado depois de
  // salvar, editar ou excluir.
  static const Duration _groupMemoryTtl = Duration(seconds: 20);
  final Map<String, ({DateTime at, List<Map<String, dynamic>> raw})>
      _groupMatchesMemory = {};
  final Map<String, Future<List<Map<String, dynamic>>>> _groupMatchesInFlight =
      {};
  int _groupMatchesGeneration = 0;

  void _invalidateGroupMatches() {
    _groupMatchesGeneration++;
    _groupMatchesMemory.clear();
    _groupMatchesInFlight.clear();
  }

  /// Executa uma escrita limpando a memória antes e depois dela.
  Future<T> _writing<T>(Future<T> Function() body) async {
    _invalidateGroupMatches();
    try {
      return await body();
    } finally {
      _invalidateGroupMatches();
    }
  }

  Future<List<Map<String, dynamic>>> _loadGroupMatchesRaw(
      String groupId, String cacheKey) {
    final hit = _groupMatchesMemory[groupId];
    if (hit != null && DateTime.now().difference(hit.at) < _groupMemoryTtl) {
      return Future.value(hit.raw);
    }
    final running = _groupMatchesInFlight[groupId];
    if (running != null) return running;

    final generation = _groupMatchesGeneration;
    late final Future<List<Map<String, dynamic>>> future;
    future = _fetchGroupMatchesRaw(groupId, cacheKey).then((raw) {
      if (generation == _groupMatchesGeneration) {
        _groupMatchesMemory[groupId] = (at: DateTime.now(), raw: raw);
      }
      return raw;
    }).whenComplete(() {
      if (identical(_groupMatchesInFlight[groupId], future)) {
        _groupMatchesInFlight.remove(groupId);
      }
    });
    _groupMatchesInFlight[groupId] = future;
    return future;
  }

  Future<List<Map<String, dynamic>>> _fetchGroupMatchesRaw(
      String groupId, String cacheKey) async {
    final matchesResp = await _client
        .from("matches")
        .select("*, match_lineups(*), match_events(*)")
        .eq("group_id", groupId)
        .order("played_at", ascending: false)
        .timeout(_netTimeout);

    final rawMatches = (matchesResp as List)
        .map((m) => Map<String, dynamic>.from(m as Map))
        .toList();
    await _cache.write(cacheKey, rawMatches);
    return rawMatches;
  }

  /// Partidas já finalizadas mas ainda na fila de envio, no formato do banco.
  /// Assim Histórico/Ranking/Estatísticas mostram a partida na hora, mesmo
  /// offline ou antes do upload terminar.
  Future<List<MatchModel>> _pendingMatches({String? sessionId, String? groupId}) async {
    final jobs = await SupabaseMatchOutbox.readAll();
    final out = <MatchModel>[];
    for (final job in jobs) {
      final match = Map<String, dynamic>.from(job['match'] as Map);
      if (sessionId != null && match['session_id']?.toString() != sessionId) continue;
      if (groupId != null && match['group_id']?.toString() != groupId) continue;
      final id = job['match_id'].toString();
      out.add(MatchModel.fromMap({
        ...match,
        'id': id,
        'match_lineups': (job['lineups'] as List)
            .map((e) => {...Map<String, dynamic>.from(e as Map), 'match_id': id})
            .toList(),
        'match_events': (job['events'] as List)
            .map((e) => {...Map<String, dynamic>.from(e as Map), 'match_id': id})
            .toList(),
      }));
    }
    return out;
  }

  @override
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId) async {
    final cacheKey = 'matches:session:$sessionId';
    final cached = await _cache.read(cacheKey);
    if (cached != null) {
      final fromCache = cached.asMapList().map(MatchModel.fromMap).toList();
      return _mergePendingSession(sessionId, fromCache);
    }
    final pending = await _pendingMatches(sessionId: sessionId);
    if (pending.isNotEmpty) return pending;
    return null;
  }

  /// Fetches all matches for a session with lineups (including players) and events.
  /// Cache-first em caso de falha de rede + partidas pendentes de upload.
  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async {
    final cacheKey = 'matches:session:$sessionId';
    List<MatchModel> remote = [];
    bool loaded = false;
    Object? lastError;
    // Já sabemos que está sem internet: mostra o cache na hora, sem esperar
    // os 8 s de timeout de cada tentativa (e sem o caminho antigo, que faz
    // uma consulta de rede por partida).
    if (OfflineCooldown.isOffline) {
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        _lastLoadFromCache = true;
        final fromCache = cached.asMapList().map(MatchModel.fromMap).toList();
        return _mergePendingSession(sessionId, fromCache);
      }
      final pending = await _pendingMatches(sessionId: sessionId);
      if (pending.isNotEmpty) {
        _lastLoadFromCache = true;
        return pending;
      }
      _lastLoadFromCache = false;
      throw Exception('Sem conexão.');
    }
    try {
      final matchesResp = await _client
          .from("matches")
          .select("*, match_lineups(*, players(*)), match_events(*)")
          .eq("session_id", sessionId)
          .order("played_at", ascending: true)
          .timeout(_netTimeout);

      final raw = (matchesResp as List)
          .map((m) => Map<String, dynamic>.from(m as Map))
          .toList();
      await _cache.write(cacheKey, raw);
      remote = raw.map(MatchModel.fromMap).toList();
      loaded = true;
      _lastLoadFromCache = false;
      OfflineCooldown.markOnline();
    } catch (e) {
      lastError = e;
      OfflineCooldown.recordError(e);
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        remote = cached.asMapList().map(MatchModel.fromMap).toList();
        loaded = true;
        _lastLoadFromCache = true;
      }
    }

    if (!loaded && !OfflineCooldown.isOffline) {
      // Erro que não é falta de internet e sem cache: tenta o caminho antigo.
      try {
        final matchesResp = await _client
            .from("matches")
            .select()
            .eq("session_id", sessionId)
            .order("played_at", ascending: true)
            .timeout(_netTimeout);
        for (final m in (matchesResp as List)) {
          final matchMap = Map<String, dynamic>.from(m as Map);
          final matchId = matchMap["id"]?.toString() ?? "";
          matchMap["match_lineups"] = await _client
              .from("match_lineups")
              .select("*, players(*)")
              .eq("match_id", matchId)
              .timeout(_netTimeout);
          matchMap["match_events"] =
              await _client.from("match_events").select().eq("match_id", matchId).timeout(_netTimeout);
          remote.add(MatchModel.fromMap(matchMap));
        }
        loaded = true;
        _lastLoadFromCache = false;
      } catch (e) {
        lastError = e;
        OfflineCooldown.recordError(e);
      }
    }

    if (!loaded) {
      final pending = await _pendingMatches(sessionId: sessionId);
      if (pending.isNotEmpty) {
        _lastLoadFromCache = true;
        return pending;
      }
      _lastLoadFromCache = false;
      if (lastError != null) throw lastError;
    }

    return _mergePendingSession(sessionId, remote);
  }

  Future<List<MatchModel>> _mergePendingSession(
      String sessionId, List<MatchModel> remote) async {
    final pending = await _pendingMatches(sessionId: sessionId);
    if (pending.isEmpty) return remote;
    final known = remote.map((m) => m.id).toSet();
    return [...remote, ...pending.where((m) => !known.contains(m.id))];
  }

  /// Fetches all matches belonging to a group. `matches` already carries its
  /// own group_id column, so there's no need to go through sessions/seasons.
  /// Returns every match for a group, with lineups and events.
  ///
  /// Two performance notes vs. a naive `select('*, match_lineups(*, players(*)), match_events(*)')`:
  /// - We don't join `players(*)` inside `match_lineups` here. The only
  ///   caller (SeasonStatsScreen) already loads the full player list
  ///   separately and falls back to it by `player_id`, so joining the full
  ///   player row into *every lineup row of every match* was pure duplicated
  ///   payload -- for a group with hundreds of matches this was the single
  ///   biggest contributor to how long the Estatísticas screen took to load.
  /// - Results are cached locally so a slow/flaky connection doesn't mean a
  ///   blank screen -- same pattern as PlayersRepository.getPlayersByGroup.
  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(
    String sessionId,
  ) async {
    final response = await _client
        .from('matches')
        .select('*, match_lineups(*, players(*)), match_events(*)')
        .eq('session_id', sessionId)
        .order('played_at', ascending: true)
        .timeout(_netTimeout);
    return (response as List)
        .whereType<Map>()
        .map((item) => MatchModel.fromMap(Map<String, dynamic>.from(item)))
        .toList();
  }

  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async {
    final cacheKey = 'matches:group:$groupId';
    final cached = await _cache.read(cacheKey);
    if (cached != null) {
      final fromCache = cached.asMapList().map(MatchModel.fromMap).toList();
      return _withPendingForGroup(groupId, fromCache);
    }
    final pending = await _pendingMatches(groupId: groupId);
    if (pending.isNotEmpty) return pending.reversed.toList();
    return null;
  }

  Future<List<MatchModel>> getMatchesByGroup(String groupId) async {
    final cacheKey = 'matches:group:$groupId';
    if (OfflineCooldown.isOffline) {
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        return _withPendingForGroup(
            groupId, cached.asMapList().map((m) => MatchModel.fromMap(m)).toList());
      }
    }
    try {
      final rawMatches = await _loadGroupMatchesRaw(groupId, cacheKey);
      OfflineCooldown.markOnline();
      return _withPendingForGroup(
          groupId, rawMatches.map((m) => MatchModel.fromMap(m)).toList());
    } catch (e) {
      OfflineCooldown.recordError(e);
      // Antes isso falhava em silêncio (por isso o elenco aparecia todo
      // zerado sem nenhuma pista do motivo). Logamos o erro real agora.
      // ignore: avoid_print
      print('getMatchesByGroup($groupId) failed: $e');
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        return _withPendingForGroup(
            groupId, cached.asMapList().map((m) => MatchModel.fromMap(m)).toList());
      }
      return _withPendingForGroup(groupId, []);
    }
  }

  Future<List<MatchModel>> _withPendingForGroup(
      String groupId, List<MatchModel> remote) async {
    final pending = await _pendingMatches(groupId: groupId);
    if (pending.isEmpty) return remote;
    final known = remote.map((m) => m.id).toSet();
    // getMatchesByGroup vem do mais novo pro mais antigo.
    return [...pending.reversed.where((m) => !known.contains(m.id)), ...remote];
  }

  /// Envio idempotente de uma partida (usado pela fila de pendências).
  ///
  /// - O id da partida vem do app, então `upsert` torna o reenvio seguro.
  /// - Lineups e eventos vão em paralelo (antes eram sequenciais), cortando
  ///   uma ida-e-volta de rede inteira.
  /// - Em reenvio, apaga o que uma tentativa anterior possa ter deixado pela
  ///   metade antes de inserir de novo.
  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) =>
      _writing(() => _savePendingMatchImpl(
            matchId: matchId,
            match: match,
            lineups: lineups,
            events: events,
            isRetry: isRetry,
          ));

  /// Envia o registro da partida via [upsertMatch]; se o servidor responder
  /// `PostgrestException` `PGRST204` citando `extras` (script 002 ainda não
  /// rodado), reenvia imediatamente sem a chave `extras`.
  static Future<void> upsertMatchWithExtrasFallback(
    Map<String, dynamic> matchPayload,
    Future<void> Function(Map<String, dynamic> payload) upsertMatch,
  ) async {
    try {
      await upsertMatch(matchPayload);
    } on PostgrestException catch (e) {
      final citesExtras =
          e.message.toLowerCase().contains('extras') ||
          (e.details?.toString().toLowerCase().contains('extras') ?? false);
      if (matchPayload.containsKey('extras') &&
          e.code == 'PGRST204' &&
          citesExtras) {
        final fallback = Map<String, dynamic>.from(matchPayload)
          ..remove('extras');
        await upsertMatch(fallback);
        return;
      }
      rethrow;
    }
  }

  Future<void> _savePendingMatchImpl({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {
    await upsertMatchWithExtrasFallback(
      <String, dynamic>{...match, "id": matchId},
      (payload) => _client.from("matches").upsert(payload),
    );

    if (isRetry) {
      await Future.wait([
        _client.from("match_lineups").delete().eq("match_id", matchId),
        _client.from("match_events").delete().eq("match_id", matchId),
      ]);
    }

    await Future.wait([
      if (lineups.isNotEmpty)
        _client
            .from("match_lineups")
            .insert(lineups.map((e) => {...e, "match_id": matchId}).toList()),
      if (events.isNotEmpty)
        _client
            .from("match_events")
            .insert(events.map((e) => {...e, "match_id": matchId}).toList()),
    ]);

    if (!_loggedMatchCreates.contains(matchId)) {
      final gid = match['group_id']?.toString();
      if (gid != null && gid.isNotEmpty) {
        _loggedMatchCreates.add(matchId);
        await _logs?.log(
          groupId: gid,
          action: ActionLogsRepository.actionMatchCreate,
          details: {
            'match_id': matchId,
            if (match['session_id'] != null) 'session_id': match['session_id'],
            if (match['score_red'] != null) 'score_red': match['score_red'],
            if (match['score_white'] != null)
              'score_white': match['score_white'],
            if (match['played_at'] != null) 'played_at': match['played_at'],
            if (isRetry) 'offline': true,
          },
        );
      }
    }
  }

  /// Saves a complete match including lineups, events, and rating history
  Future<MatchModel> saveFullMatch({
    required String sessionId,
    required String groupId,
    required int teamAScore,
    required int teamBScore,
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    String? status,
    required List<MatchLineupModel> lineups,
    required List<MatchEventModel> events,
    String? seasonId,
    List<RatingHistoryModel> ratingHistory = const [],
  }) async {
    _invalidateGroupMatches();
    final effectiveStart = startTime ?? DateTime.now();
    // Prefer the real elapsed time tracked by the match screen (already
    // discounts pauses) over deriving it from start/end timestamps.
    final effectiveDuration =
        durationSeconds ?? (endTime != null ? endTime.difference(effectiveStart).inSeconds : null);
    final matchPayload = {
      "id": _uuid.v4(),
      "session_id": sessionId,
      "group_id": groupId,
      "score_red": teamAScore,
      "score_white": teamBScore,
      "played_at": effectiveStart.toIso8601String(),
      if (effectiveDuration != null) "duration_seconds": effectiveDuration,
    };

    final matchResp = await _client
        .from("matches")
        .insert(matchPayload)
        .select()
        .single();

    final matchId = matchResp["id"]?.toString() ?? "";

    if (lineups.isNotEmpty) {
      final lineupBatch = lineups.map((e) {
        final map = e.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("match_lineups").insert(lineupBatch);
    }

    if (events.isNotEmpty) {
      final eventsBatch = events.map((ev) {
        final map = ev.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("match_events").insert(eventsBatch);
    }

    if (ratingHistory.isNotEmpty) {
      final ratingsBatch = ratingHistory.map((r) {
        final map = r.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("rating_history").insert(ratingsBatch);
    }

    return MatchModel(
      id: matchId,
      sessionId: sessionId,
      startTime: startTime,
      endTime: endTime,
      status: status,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      durationSeconds: effectiveDuration,
      lineups: lineups.map((e) => e.copyWith(matchId: matchId)).toList(),
      events: events.map((ev) => ev.copyWith(matchId: matchId)).toList(),
    );
  }

  Future<MatchModel> updateFullMatch({
    required String matchId,
    required String sessionId,
    required int teamAScore,
    required int teamBScore,
    DateTime? startTime,
    DateTime? endTime,
    int? durationSeconds,
    String? status,
    required List<MatchLineupModel> lineups,
    required List<MatchEventModel> events,
    String? seasonId,
    List<RatingHistoryModel> ratingHistory = const [],
  }) async {
    _invalidateGroupMatches();
    final effectiveDuration = durationSeconds ??
        ((startTime != null && endTime != null)
            ? endTime.difference(startTime).inSeconds
            : null);
    final matchPayload = {
      "score_red": teamAScore,
      "score_white": teamBScore,
      if (startTime != null) "played_at": startTime.toIso8601String(),
      if (effectiveDuration != null) "duration_seconds": effectiveDuration,
    };

    final matchResp = await _client
        .from("matches")
        .update(matchPayload)
        .eq("id", matchId)
        .select()
        .single();

    if (matchResp.isEmpty) {
      throw Exception("Falha ao atualizar partida no Supabase.");
    }

    await _client.from("match_events").delete().eq("match_id", matchId);
    await _client.from("match_lineups").delete().eq("match_id", matchId);
    await _client.from("rating_history").delete().eq("match_id", matchId);

    if (lineups.isNotEmpty) {
      final lineupBatch = lineups.map((e) {
        final map = e.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("match_lineups").insert(lineupBatch);
    }

    if (events.isNotEmpty) {
      final eventsBatch = events.map((ev) {
        final map = ev.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("match_events").insert(eventsBatch);
    }

    if (ratingHistory.isNotEmpty) {
      final ratingsBatch = ratingHistory.map((r) {
        final map = r.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("rating_history").insert(ratingsBatch);
    }

    return MatchModel(
      id: matchId,
      sessionId: sessionId,
      startTime: startTime,
      endTime: endTime,
      status: status,
      teamAScore: teamAScore,
      teamBScore: teamBScore,
      durationSeconds: effectiveDuration,
      lineups: lineups.map((e) => e.copyWith(matchId: matchId)).toList(),
      events: events.map((ev) => ev.copyWith(matchId: matchId)).toList(),
    );
  }

  @override
  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,
    List<MatchLineupModel>? lineups,
  }) =>
      _writing(() => _updatePartialMatchImpl(
            matchId: matchId,
            teamAScore: teamAScore,
            teamBScore: teamBScore,
            events: events,
            lineups: lineups,
          ));

  Future<MatchModel> _updatePartialMatchImpl({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,
    List<MatchLineupModel>? lineups,
  }) async {
    // Ordem pensada para uma falha no meio NÃO apagar dados: primeiro entra o
    // que é novo, por último sai o que é antigo.
    if (lineups != null) {
      await _syncLineups(matchId, lineups);
    }

    await _client
        .from("matches")
        .update({"score_red": teamAScore, "score_white": teamBScore})
        .eq("id", matchId);

    final oldEvents = await _client
        .from("match_events")
        .select("id")
        .eq("match_id", matchId);
    final oldIds = [
      for (final row in (oldEvents as List))
        if (row is Map && row["id"] != null) row["id"],
    ];

    if (events.isNotEmpty) {
      final eventsBatch = events.map((ev) {
        final map = ev.toMap(includeId: false);
        map["match_id"] = matchId;
        return map;
      }).toList();
      await _client.from("match_events").insert(eventsBatch);
    }

    if (oldIds.isNotEmpty) {
      await _client.from("match_events").delete().inFilter("id", oldIds);
    }

    final matchesResp = await _client
        .from("matches")
        .select("*, match_lineups(*, players(*)), match_events(*)")
        .eq("id", matchId)
        .single();

    final updated = MatchModel.fromMap(Map<String, dynamic>.from(matchesResp));
    final gid = matchesResp['group_id']?.toString();
    if (gid != null && gid.isNotEmpty) {
      await _logs?.log(
        groupId: gid,
        action: ActionLogsRepository.actionMatchUpdate,
        details: {
          'match_id': updated.id,
          'session_id': updated.sessionId,
          'score_red': updated.teamAScore,
          'score_white': updated.teamBScore,
          if (updated.startTime != null)
            'played_at': updated.startTime!.toIso8601String(),
        },
      );
    }
    return updated;
  }

  /// Faz a escalação do banco ficar igual a [lineups], mexendo só no que mudou:
  /// insere quem entrou, atualiza time/goleiro de quem ficou e, por último,
  /// remove quem saiu.
  Future<void> _syncLineups(
    String matchId,
    List<MatchLineupModel> lineups,
  ) async {
    final existingRows = await _client
        .from("match_lineups")
        .select("id, player_id, team, is_goalkeeper")
        .eq("match_id", matchId);
    final existing = <String, Map<String, dynamic>>{
      for (final row in (existingRows as List))
        if (row is Map) row["player_id"].toString(): Map<String, dynamic>.from(row),
    };
    final wanted = <String, MatchLineupModel>{
      for (final l in lineups)
        if (l.playerId.isNotEmpty) l.playerId: l,
    };

    final toInsert = [
      for (final e in wanted.entries)
        if (!existing.containsKey(e.key))
          {
            ...e.value.toMap(includeId: false),
            "match_id": matchId,
          },
    ];
    if (toInsert.isNotEmpty) {
      await _client.from("match_lineups").insert(toInsert);
    }

    for (final e in wanted.entries) {
      final row = existing[e.key];
      if (row == null) continue;
      final newTeam = e.value.isTeamA ? "red" : "white";
      final oldTeam = (row["team"] ?? "").toString().toLowerCase();
      final oldIsRed = oldTeam == "red" || oldTeam == "vermelho" || oldTeam == "team a";
      final teamChanged = (newTeam == "red") != oldIsRed;
      final gkChanged = (row["is_goalkeeper"] == true) != e.value.isGoalkeeper;
      if (teamChanged || gkChanged) {
        await _client
            .from("match_lineups")
            .update({"team": newTeam, "is_goalkeeper": e.value.isGoalkeeper})
            .eq("id", row["id"]);
      }
    }

    final removedIds = [
      for (final e in existing.entries)
        if (!wanted.containsKey(e.key)) e.value["id"],
    ];
    if (removedIds.isNotEmpty) {
      await _client.from("match_lineups").delete().inFilter("id", removedIds);
    }
  }

  @override
  Future<void> deleteMatch(String matchId) =>
      _writing(() => _deleteMatchImpl(matchId));

  Future<void> _deleteMatchImpl(String matchId) async {
    Map<String, dynamic>? existing;
    try {
      final row = await _client
          .from("matches")
          .select("group_id, session_id, score_red, score_white, played_at")
          .eq("id", matchId)
          .maybeSingle();
      if (row != null) existing = Map<String, dynamic>.from(row);
    } catch (_) {}

    await _client.from("match_events").delete().eq("match_id", matchId);
    await _client.from("match_lineups").delete().eq("match_id", matchId);
    await _client.from("rating_history").delete().eq("match_id", matchId);
    await _client.from("matches").delete().eq("id", matchId);

    final sessionId = existing?['session_id']?.toString();
    final gid = existing?['group_id']?.toString();
    if (sessionId != null && sessionId.isNotEmpty) {
      await _cache.invalidate('matches:session:$sessionId');
    }
    if (gid != null && gid.isNotEmpty) {
      await _cache.invalidate('matches:group:$gid');
    }

    if (gid != null && gid.isNotEmpty) {
      await _logs?.log(
        groupId: gid,
        action: ActionLogsRepository.actionMatchDelete,
        details: {
          'match_id': matchId,
          if (sessionId != null) 'session_id': sessionId,
          if (existing?['score_red'] != null)
            'score_red': existing!['score_red'],
          if (existing?['score_white'] != null)
            'score_white': existing!['score_white'],
          if (existing?['played_at'] != null)
            'played_at': existing!['played_at'],
        },
      );
    }
  }
}
