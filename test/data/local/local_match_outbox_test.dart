import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_match_outbox.dart';
import 'package:app_do_fut/data/local/local_matches_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late AppDatabase db;
  late LocalMatchesRepository matchesRepo;
  late LocalMatchOutbox outbox;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase.forTesting(NativeDatabase.memory());
    matchesRepo = LocalMatchesRepository(db);
    outbox = LocalMatchOutbox(matchesRepository: matchesRepo);

    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: 'g1',
            name: 'Pelada Local',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            id: 's1',
            groupId: 'g1',
            title: 'Pelada #1',
            sessionDate: '2026-12-24',
          ),
        );
    await db.into(db.players).insert(
          PlayersCompanion.insert(
            id: 'p1',
            name: 'Enzo',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    await db.into(db.players).insert(
          PlayersCompanion.insert(
            id: 'p2',
            name: 'Lucas',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  test('enqueue grava partida direto no SQLite, mantém contadores zerados e não usa pending_matches_v1', () async {
    expect(outbox.pending.value, 0);
    expect(outbox.failed.value, 0);
    expect(outbox.lastError.value, isNull);

    await outbox.enqueue({
      'match_id': 'm-outbox-1',
      'match': {
        'id': 'm-outbox-1',
        'session_id': 's1',
        'group_id': 'g1',
        'score_red': 2,
        'score_white': 1,
        'played_at': '2026-12-24T19:30:00.000Z',
        'duration_seconds': 400,
      },
      'lineups': [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p2', 'team': 'white', 'is_goalkeeper': true},
      ],
      'events': [
        {
          'player_id': 'p1',
          'event_type': 'goal',
          'team': 'red',
          'event_time': '03:10',
        },
      ],
    });

    // Contadores continuam sempre 0 e lastError sempre null
    expect(outbox.pending.value, 0);
    expect(outbox.failed.value, 0);
    expect(outbox.lastError.value, isNull);

    // Não toca na chave pending_matches_v1 do SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.containsKey('pending_matches_v1'), isFalse);

    // Partida já está salva no banco local
    final saved = await matchesRepo.getMatchesBySession('s1');
    expect(saved, hasLength(1));
    expect(saved.single.id, 'm-outbox-1');
    expect(saved.single.teamAScore, 2);
    expect(saved.single.teamBScore, 1);
    expect(saved.single.lineups, hasLength(2));
    expect(saved.single.events, hasLength(1));
  });

  test('flush, refreshCounts, retryFailed, discardFailed são no-op e failedJobs retorna []', () async {
    await outbox.flush();
    await outbox.refreshCounts();
    await outbox.retryFailed('m-any');
    await outbox.discardFailed('m-any');

    expect(await outbox.failedJobs(), isEmpty);
    expect(outbox.pending.value, 0);
    expect(outbox.failed.value, 0);
    expect(outbox.lastError.value, isNull);
  });
}
