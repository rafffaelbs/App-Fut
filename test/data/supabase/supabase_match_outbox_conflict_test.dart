import 'package:app_do_fut/data/supabase/supabase_match_outbox.dart';
import 'package:app_do_fut/domain/repositories/conflicts_repository.dart';
import 'package:app_do_fut/models/group_conflict_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_app_services.dart';

class _FakeConflictsRepo implements ConflictsRepository {
  bool tableExists = true;
  final List<Map<String, dynamic>> created = [];

  @override
  Future<bool> createMatchConflict({
    required String groupId,
    required String? sessionId,
    required String itemId,
    required String existingId,
    required Map<String, dynamic> payload,
    String? uploadedByName,
  }) async {
    if (!tableExists) return false;
    created.add({'group_id': groupId, 'item_id': itemId, 'existing_id': existingId});
    return true;
  }

  @override
  Future<List<GroupConflictModel>> getConflicts(String groupId) async => const [];

  @override
  Future<int> countPending(String groupId) async => 0;

  @override
  Future<bool> claimDecision({
    required String conflictId,
    required String decision,
    String? decidedByName,
  }) async =>
      true;

  @override
  Future<void> revertToPending(String conflictId) async {}
}

class _SessionMatchesRepo extends StubMatchesRepository {
  List<MatchModel> sessionMatches = const [];
  bool throwOnGetBySession = false;
  int saveCalls = 0;

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async {
    if (throwOnGetBySession) throw Exception('offline');
    return sessionMatches;
  }

  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {
    saveCalls++;
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  Map<String, dynamic> sampleJob(String id) => {
        'match_id': id,
        'match': {
          'group_id': 'g1',
          'session_id': 's1',
          'score_red': 2,
          'score_white': 1,
          'played_at': DateTime.utc(2027, 1, 1, 19, 0).toIso8601String(),
          'duration_seconds': 420,
        },
        'lineups': [
          {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
          {'player_id': 'p2', 'team': 'white', 'is_goalkeeper': false},
        ],
        'events': [],
      };

  MatchModel existingMatch() => MatchModel(
        id: 'm-existing',
        sessionId: 's1',
        teamAScore: 2,
        teamBScore: 1,
        startTime: DateTime.utc(2027, 1, 1, 19, 1),
        durationSeconds: 420,
        lineups: [
          MatchLineupModel(id: 1, matchId: 'm-existing', playerId: 'p1', team: 'red'),
          MatchLineupModel(id: 2, matchId: 'm-existing', playerId: 'p2', team: 'white'),
        ],
      );

  test('partida repetida vai para group_conflicts e sai da fila local', () async {
    final matchesRepo = _SessionMatchesRepo()..sessionMatches = [existingMatch()];
    final conflictsRepo = _FakeConflictsRepo();
    final outbox = SupabaseMatchOutbox(
      matchesRepository: matchesRepo,
      conflictsRepository: conflictsRepo,
    );

    await outbox.enqueue(sampleJob('m-new'));
    await outbox.flush();

    expect(matchesRepo.saveCalls, 0);
    expect(conflictsRepo.created, hasLength(1));
    expect(outbox.pending.value, 0);
    expect(outbox.conflictsHeld.value, 1);
  });

  test('tabela group_conflicts ausente envia a partida normalmente', () async {
    final matchesRepo = _SessionMatchesRepo()..sessionMatches = [existingMatch()];
    final conflictsRepo = _FakeConflictsRepo()..tableExists = false;
    final outbox = SupabaseMatchOutbox(
      matchesRepository: matchesRepo,
      conflictsRepository: conflictsRepo,
    );

    await outbox.enqueue(sampleJob('m-new'));
    await outbox.flush();

    expect(matchesRepo.saveCalls, 1);
    expect(outbox.pending.value, 0);
  });

  test('falha de rede na checagem mantém partida na fila sem perder dados', () async {
    final matchesRepo = _SessionMatchesRepo()..throwOnGetBySession = true;
    final conflictsRepo = _FakeConflictsRepo();
    final outbox = SupabaseMatchOutbox(
      matchesRepository: matchesRepo,
      conflictsRepository: conflictsRepo,
    );

    await outbox.enqueue(sampleJob('m-new'));
    await outbox.flush();

    expect(matchesRepo.saveCalls, 0);
    expect(outbox.pending.value, 1);
  });
}
