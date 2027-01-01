import 'dart:io';

import 'package:app_do_fut/data/supabase/cache_store.dart';
import 'package:app_do_fut/data/supabase/matches_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/services/partial_match_discard_helper.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../helpers/test_app_services.dart';

class _FakeMatchesRepo extends StubMatchesRepository {
  List<MatchModel> sessionMatches = const [];
  bool throwOnGet = false;
  bool throwOnDelete = false;
  final List<String> deletedIds = [];

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async {
    if (throwOnGet) throw Exception('offline');
    return sessionMatches;
  }

  @override
  Future<void> deleteMatch(String matchId) async {
    if (throwOnDelete) throw Exception('sem permissão');
    deletedIds.add(matchId);
  }
}

class _TrackingOutbox extends StubMatchOutbox {
  final List<String> discardedIds = [];

  @override
  Future<void> discardFailed(String matchId) async {
    discardedIds.add(matchId);
  }
}

class _OfflineHttpClient extends http.BaseClient {
  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    throw const SocketException('Sem internet');
  }
}

void main() {
  Map<String, dynamic> failedJob() => {
        'match_id': 'm1',
        'match': {'session_id': 's1', 'group_id': 'g1'},
        'lineups': [
          {'player_id': 'p1', 'team': 'red'},
          {'player_id': 'p2', 'team': 'white'},
        ],
        'events': [
          {'player_id': 'p1', 'event_type': 'goal'},
        ],
      };

  test('partida incompleta no servidor é apagada antes de sair da fila', () async {
    final repo = _FakeMatchesRepo()
      ..sessionMatches = [
        MatchModel(
          id: 'm1',
          sessionId: 's1',
          teamAScore: 1,
          teamBScore: 0,
          lineups: [
            MatchLineupModel(id: 1, matchId: 'm1', playerId: 'p1', team: 'red'),
          ],
          events: const [],
        ),
      ];
    final outbox = _TrackingOutbox();

    final ok = await PartialMatchDiscardHelper.discardFailedJob(
      job: failedJob(),
      matchesRepo: repo,
      outbox: outbox,
    );

    expect(ok, isTrue);
    expect(repo.deletedIds, ['m1']);
    expect(outbox.discardedIds, ['m1']);
  });

  test('partida completa no servidor é mantida e só sai da fila', () async {
    final repo = _FakeMatchesRepo()
      ..sessionMatches = [
        MatchModel(
          id: 'm1',
          sessionId: 's1',
          teamAScore: 1,
          teamBScore: 0,
          lineups: [
            MatchLineupModel(id: 1, matchId: 'm1', playerId: 'p1', team: 'red'),
            MatchLineupModel(id: 2, matchId: 'm1', playerId: 'p2', team: 'white'),
          ],
          events: [
            MatchEventModel(id: 1, matchId: 'm1', playerId: 'p1', eventType: 'goal'),
          ],
        ),
      ];
    final outbox = _TrackingOutbox();

    final ok = await PartialMatchDiscardHelper.discardFailedJob(
      job: failedJob(),
      matchesRepo: repo,
      outbox: outbox,
    );

    expect(ok, isTrue);
    expect(repo.deletedIds, isEmpty);
    expect(outbox.discardedIds, ['m1']);
  });

  test('partida inexistente no servidor só sai da fila', () async {
    final repo = _FakeMatchesRepo()..sessionMatches = const [];
    final outbox = _TrackingOutbox();

    final ok = await PartialMatchDiscardHelper.discardFailedJob(
      job: failedJob(),
      matchesRepo: repo,
      outbox: outbox,
    );

    expect(ok, isTrue);
    expect(repo.deletedIds, isEmpty);
    expect(outbox.discardedIds, ['m1']);
  });

  test('sem internet não tira da fila calado (retorna false)', () async {
    final repo = _FakeMatchesRepo()..throwOnGet = true;
    final outbox = _TrackingOutbox();

    final ok = await PartialMatchDiscardHelper.discardFailedJob(
      job: failedJob(),
      matchesRepo: repo,
      outbox: outbox,
    );

    expect(ok, isFalse);
    expect(outbox.discardedIds, isEmpty);
  });

  test('erro ao apagar no servidor não tira da fila', () async {
    final repo = _FakeMatchesRepo()
      ..throwOnDelete = true
      ..sessionMatches = [
        MatchModel(
          id: 'm1',
          sessionId: 's1',
          teamAScore: 1,
          teamBScore: 0,
          lineups: const [],
          events: const [],
        ),
      ];
    final outbox = _TrackingOutbox();

    await expectLater(
      () => PartialMatchDiscardHelper.discardFailedJob(
        job: failedJob(),
        matchesRepo: repo,
        outbox: outbox,
      ),
      throwsException,
    );
    expect(outbox.discardedIds, isEmpty);
  });

  test('B2: SupabaseMatchesRepository real sem rede retorna checkFailed mesmo com cache preenchido', () async {
    SharedPreferences.setMockInitialValues({});
    final cache = CacheStore();
    // Preenche cache com lista vazia para simular o cenário perigoso antigo.
    await cache.write('matches:session:s1', const []);

    final client = SupabaseClient(
      'https://example.supabase.co',
      'anon-key',
      httpClient: _OfflineHttpClient(),
    );
    final realRepo = SupabaseMatchesRepository(client: client, cache: cache);

    final state = await PartialMatchDiscardHelper.inspectFailedJob(
      failedJob(),
      realRepo,
    );

    expect(state, PartialMatchServerState.checkFailed);
  });
}
