import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_matches_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalMatchesRepository repo;

  Future<void> seedBase() async {
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: 'g1',
            name: 'Pelada Teste',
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
    for (final entry in {
      'p1': 'Enzo',
      'p2': 'Lucas',
      'p3': 'Pedro',
      'p4': 'Gabriel',
    }.entries) {
      await db.into(db.players).insert(
            PlayersCompanion.insert(
              id: entry.key,
              name: entry.value,
              createdAt: '2026-12-24T10:00:00Z',
              rating: const Value(7.5),
              totalGames: const Value(10),
            ),
          );
    }
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalMatchesRepository(db);
    await seedBase();
  });

  tearDown(() async {
    await db.close();
  });

  test(
    'savePendingMatch, getMatchesBySession (ASC) e getMatchesByGroup (DESC) retornam MatchModel completo',
    () async {
      await repo.savePendingMatch(
        matchId: 'm1',
        match: {
          'session_id': 's1',
          'group_id': 'g1',
          'score_red': 2,
          'score_white': 1,
          'played_at': '2026-12-24T18:00:00.000Z',
          'duration_seconds': 420,
        },
        lineups: [
          {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': true},
          {'player_id': 'p2', 'team': 'red', 'is_goalkeeper': false},
          {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': true},
          {'player_id': 'p4', 'team': 'white', 'is_goalkeeper': false},
        ],
        events: [
          {
            'player_id': 'p2',
            'assist_player_id': 'p1',
            'event_type': 'goal',
            'team': 'red',
            'event_time': '02:15',
          },
          {
            'player_id': 'p4',
            'assist_player_id': null,
            'event_type': 'goal',
            'team': 'white',
            'event_time': '05:00',
          },
        ],
      );

      await repo.savePendingMatch(
        matchId: 'm2',
        match: {
          'session_id': 's1',
          'group_id': 'g1',
          'score_red': 0,
          'score_white': 0,
          'played_at': '2026-12-24T18:15:00.000Z',
          'duration_seconds': 360,
        },
        lineups: [
          {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
          {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
        ],
        events: const [],
      );

      // getMatchesBySession ordena played_at ASC
      final bySession = await repo.getMatchesBySession('s1');
      expect(bySession.map((m) => m.id).toList(), ['m1', 'm2']);

      final m1 = bySession.first;
      expect(m1.sessionId, 's1');
      expect(m1.teamAScore, 2);
      expect(m1.teamBScore, 1);
      expect(m1.durationSeconds, 420);
      expect(m1.startTime, DateTime.parse('2026-12-24T18:00:00.000Z'));

      expect(m1.lineups, hasLength(4));
      expect(m1.players.red.map((p) => p.id).toSet(), {'p1', 'p2'});
      expect(m1.players.white.map((p) => p.id).toSet(), {'p3', 'p4'});
      expect(m1.players.gkRed?.id, 'p1');
      expect(m1.players.gkRed?.name, 'Enzo');
      expect(m1.players.gkWhite?.id, 'p3');

      expect(m1.events, hasLength(2));
      final goalRed = m1.events.firstWhere((e) => e.playerId == 'p2');
      expect(goalRed.assistPlayerId, 'p1');
      expect(goalRed.eventType, 'goal');
      expect(goalRed.team, 'red');
      expect(goalRed.minute, '02:15');

      // getMatchesByGroup ordena played_at DESC
      final byGroup = await repo.getMatchesByGroup('g1');
      expect(byGroup.map((m) => m.id).toList(), ['m2', 'm1']);
      expect(byGroup.last.lineups, hasLength(4));
      expect(byGroup.last.events, hasLength(2));
    },
  );

  test('savePendingMatch com isRetry é idempotente e não duplica lineups nem eventos', () async {
    await repo.savePendingMatch(
      matchId: 'm-retry',
      match: {
        'session_id': 's1',
        'group_id': 'g1',
        'score_red': 1,
        'score_white': 0,
        'played_at': '2026-12-24T19:00:00.000Z',
        'duration_seconds': 300,
      },
      lineups: [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
      ],
      events: [
        {
          'player_id': 'p1',
          'event_type': 'goal',
          'team': 'red',
          'event_time': '01:00',
        },
      ],
    );

    // Reenvio com o mesmo matchId e isRetry: true
    await repo.savePendingMatch(
      matchId: 'm-retry',
      match: {
        'session_id': 's1',
        'group_id': 'g1',
        'score_red': 2,
        'score_white': 1,
        'played_at': '2026-12-24T19:00:00.000Z',
        'duration_seconds': 310,
      },
      lineups: [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': true},
        {'player_id': 'p2', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
      ],
      events: [
        {
          'player_id': 'p1',
          'event_type': 'goal',
          'team': 'red',
          'event_time': '01:00',
        },
        {
          'player_id': 'p2',
          'event_type': 'goal',
          'team': 'red',
          'event_time': '03:00',
        },
      ],
      isRetry: true,
    );

    final matches = await repo.getMatchesBySession('s1');
    expect(matches, hasLength(1));
    expect(matches.single.teamAScore, 2);
    expect(matches.single.teamBScore, 1);
    expect(matches.single.durationSeconds, 310);
    expect(matches.single.lineups, hasLength(3));
    expect(matches.single.events, hasLength(2));

    expect(await db.select(db.matches).get(), hasLength(1));
    expect(await db.select(db.matchLineups).get(), hasLength(3));
    expect(await db.select(db.matchEvents).get(), hasLength(2));
  });

  test(
    'savePendingMatch faz rollback completo quando falha no meio da transação (player_id inexistente na lineup)',
    () async {
      await expectLater(
        repo.savePendingMatch(
          matchId: 'm-fail-lineup',
          match: {
            'session_id': 's1',
            'group_id': 'g1',
            'score_red': 1,
            'score_white': 0,
            'played_at': '2026-12-24T20:00:00.000Z',
          },
          lineups: [
            {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
            {
              'player_id': 'jogador-inexistente',
              'team': 'white',
              'is_goalkeeper': false,
            },
          ],
          events: [
            {
              'player_id': 'p1',
              'event_type': 'goal',
              'team': 'red',
              'event_time': '01:00',
            },
          ],
        ),
        throwsA(isA<SqliteException>()),
      );

      // Nada pode ter ficado gravado em nenhuma das 3 tabelas
      expect(await db.select(db.matches).get(), isEmpty);
      expect(await db.select(db.matchLineups).get(), isEmpty);
      expect(await db.select(db.matchEvents).get(), isEmpty);
    },
  );

  test(
    'savePendingMatch faz rollback completo quando falha nos eventos (player_id inexistente no evento)',
    () async {
      await expectLater(
        repo.savePendingMatch(
          matchId: 'm-fail-event',
          match: {
            'session_id': 's1',
            'group_id': 'g1',
            'score_red': 1,
            'score_white': 0,
            'played_at': '2026-12-24T20:10:00.000Z',
          },
          lineups: [
            {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
            {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
          ],
          events: [
            {
              'player_id': 'jogador-inexistente',
              'event_type': 'goal',
              'team': 'red',
              'event_time': '01:00',
            },
          ],
        ),
        throwsA(isA<SqliteException>()),
      );

      expect(await db.select(db.matches).get(), isEmpty);
      expect(await db.select(db.matchLineups).get(), isEmpty);
      expect(await db.select(db.matchEvents).get(), isEmpty);
    },
  );

  test('updatePartialMatch atualiza placar, eventos e opcionalmente escalação em transação', () async {
    await repo.savePendingMatch(
      matchId: 'm-edit',
      match: {
        'session_id': 's1',
        'group_id': 'g1',
        'score_red': 1,
        'score_white': 0,
        'played_at': '2026-12-24T21:00:00.000Z',
      },
      lineups: [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
      ],
      events: [
        {'player_id': 'p1', 'event_type': 'goal', 'team': 'red', 'event_time': '01:00'},
      ],
    );

    // 1. Atualiza placar e eventos sem mexer na escalação (lineups: null)
    final updated1 = await repo.updatePartialMatch(
      matchId: 'm-edit',
      teamAScore: 1,
      teamBScore: 1,
      events: const [
        MatchEventModel(
          matchId: 'm-edit',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
          minute: '01:00',
        ),
        MatchEventModel(
          matchId: 'm-edit',
          playerId: 'p3',
          eventType: 'goal',
          team: 'white',
          minute: '04:00',
        ),
      ],
    );

    expect(updated1.teamAScore, 1);
    expect(updated1.teamBScore, 1);
    expect(updated1.lineups, hasLength(2));
    expect(updated1.events, hasLength(2));

    // 2. Atualiza também a escalação
    final updated2 = await repo.updatePartialMatch(
      matchId: 'm-edit',
      teamAScore: 2,
      teamBScore: 1,
      events: const [
        MatchEventModel(
          matchId: 'm-edit',
          playerId: 'p2',
          assistPlayerId: 'p1',
          eventType: 'goal',
          team: 'red',
          minute: '06:00',
        ),
      ],
      lineups: const [
        MatchLineupModel(matchId: 'm-edit', playerId: 'p1', team: 'red', isGoalkeeper: true),
        MatchLineupModel(matchId: 'm-edit', playerId: 'p2', team: 'red'),
        MatchLineupModel(matchId: 'm-edit', playerId: 'p4', team: 'white'),
      ],
    );

    expect(updated2.teamAScore, 2);
    expect(updated2.lineups, hasLength(3));
    expect(updated2.players.gkRed?.id, 'p1');
    expect(updated2.players.white.map((p) => p.id).toList(), ['p4']);
    expect(updated2.events, hasLength(1));
    expect(updated2.events.single.assistPlayerId, 'p1');

    // 3. Falha no meio de updatePartialMatch faz rollback mantendo estado anterior
    await expectLater(
      repo.updatePartialMatch(
        matchId: 'm-edit',
        teamAScore: 9,
        teamBScore: 9,
        events: const [
          MatchEventModel(
            matchId: 'm-edit',
            playerId: 'jogador-inexistente',
            eventType: 'goal',
            team: 'red',
          ),
        ],
      ),
      throwsA(isA<SqliteException>()),
    );

    final afterRollback = (await repo.getMatchesBySession('s1')).single;
    expect(afterRollback.teamAScore, 2);
    expect(afterRollback.teamBScore, 1);
    expect(afterRollback.events, hasLength(1));
    expect(afterRollback.events.single.playerId, 'p2');
  });

  test('deleteMatch remove partida, escalações e eventos completamente', () async {
    await repo.savePendingMatch(
      matchId: 'm-del',
      match: {
        'session_id': 's1',
        'group_id': 'g1',
        'score_red': 3,
        'score_white': 2,
        'played_at': '2026-12-24T22:00:00.000Z',
      },
      lineups: [
        {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
        {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
      ],
      events: [
        {'player_id': 'p1', 'event_type': 'goal', 'team': 'red', 'event_time': '01:00'},
      ],
    );

    await repo.deleteMatch('m-del');

    expect(await db.select(db.matches).get(), isEmpty);
    expect(await db.select(db.matchLineups).get(), isEmpty);
    expect(await db.select(db.matchEvents).get(), isEmpty);
    expect(await repo.getMatchesBySession('s1'), isEmpty);
    expect(await repo.getMatchesByGroup('g1'), isEmpty);
  });

  test(
    'deleteMatch faz rollback completo quando falha no meio da transação',
    () async {
      await repo.savePendingMatch(
        matchId: 'm-del-fail',
        match: {
          'session_id': 's1',
          'group_id': 'g1',
          'score_red': 2,
          'score_white': 1,
          'played_at': '2026-12-24T22:30:00.000Z',
        },
        lineups: [
          {'player_id': 'p1', 'team': 'red', 'is_goalkeeper': false},
          {'player_id': 'p3', 'team': 'white', 'is_goalkeeper': false},
        ],
        events: [
          {
            'player_id': 'p1',
            'event_type': 'goal',
            'team': 'red',
            'event_time': '01:00',
          },
        ],
      );

      await db.customStatement('''
        CREATE TRIGGER fail_match_delete
        BEFORE DELETE ON matches
        BEGIN
          SELECT RAISE(ABORT, 'Falha simulada ao remover partida');
        END;
      ''');

      await expectLater(
        repo.deleteMatch('m-del-fail'),
        throwsA(isA<SqliteException>()),
      );

      // Nada pode ter sido removido pela metade em nenhuma das 3 tabelas
      expect(await db.select(db.matches).get(), hasLength(1));
      expect(await db.select(db.matchLineups).get(), hasLength(2));
      expect(await db.select(db.matchEvents).get(), hasLength(1));
    },
  );
}
