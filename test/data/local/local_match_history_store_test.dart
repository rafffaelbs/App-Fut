import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_match_history_store.dart';
import 'package:app_do_fut/utils/bench_time_calculator.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalMatchHistoryStore store;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    store = LocalMatchHistoryStore(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedBaseData() async {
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
            title: 'Pelada 1',
            sessionDate: '2026-12-24',
          ),
        );
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            id: 's2',
            groupId: 'g1',
            title: 'Pelada 2',
            sessionDate: '2026-12-25',
          ),
        );
    for (final p in [
      ('p1', 'Enzo', 'icon_enzo.png'),
      ('p2', 'Carlos', 'icon_carlos.png'),
      ('p3', 'Bruno', null),
      ('p4', 'Diego', 'icon_diego.png'),
      ('p5', 'Goleiro Red', 'gk_r.png'),
      ('p6', 'Goleiro White', 'gk_w.png'),
    ]) {
      await db.into(db.players).insert(
            PlayersCompanion.insert(
              id: p.$1,
              name: p.$2,
              icon: Value(p.$3),
              createdAt: '2026-12-24T10:00:00Z',
            ),
          );
    }
  }

  group('LocalMatchHistoryStore', () {
    test('sessão sem partidas retorna hasSession false e lista vazia', () async {
      await seedBaseData();

      expect(await store.hasSession('s1'), isFalse);
      expect(await store.readSession('s1'), isEmpty);
      expect(await store.hasSession('sess-inexistente'), isFalse);
    });

    test('appendToSession é no-op e não altera o banco', () async {
      await seedBaseData();

      await store.appendToSession('s1', {
        'match_id': 'm-fake',
        'scoreRed': 3,
        'scoreWhite': 1,
      });

      expect(await store.hasSession('s1'), isFalse);
      expect(await store.readSession('s1'), isEmpty);
    });

    test('monta súmula completa a partir de matches, match_lineups, match_events e players', () async {
      await seedBaseData();

      await db.into(db.matches).insert(
            MatchesCompanion.insert(
              id: 'm1',
              sessionId: 's1',
              groupId: 'g1',
              playedAt: '2026-12-24T19:00:00.000Z',
              durationSeconds: const Value(485), // 08:05
              scoreRed: const Value(2),
              scoreWhite: const Value(1),
            ),
          );

      // Lineups: 2 linha red, 1 gk red, 2 linha white, 1 gk white
      await db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'l1',
              matchId: 'm1',
              playerId: 'p1',
              team: 'red',
              isGoalkeeper: const Value(false),
            ),
          );
      await db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'l2',
              matchId: 'm1',
              playerId: 'p2',
              team: 'red',
              isGoalkeeper: const Value(false),
            ),
          );
      await db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'l3',
              matchId: 'm1',
              playerId: 'p5',
              team: 'red',
              isGoalkeeper: const Value(true),
            ),
          );
      await db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'l4',
              matchId: 'm1',
              playerId: 'p3',
              team: 'white',
              isGoalkeeper: const Value(false),
            ),
          );
      await db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'l5',
              matchId: 'm1',
              playerId: 'p4',
              team: 'white',
              isGoalkeeper: const Value(false),
            ),
          );
      await db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'l6',
              matchId: 'm1',
              playerId: 'p6',
              team: 'white',
              isGoalkeeper: const Value(true),
            ),
          );

      // Eventos: gol com assistência + cartão amarelo
      await db.into(db.matchEvents).insert(
            MatchEventsCompanion.insert(
              id: 'e1',
              matchId: 'm1',
              eventType: 'goal',
              playerId: 'p1',
              assistPlayerId: const Value('p2'),
              team: const Value('red'),
              eventTime: const Value('02:30'),
            ),
          );
      await db.into(db.matchEvents).insert(
            MatchEventsCompanion.insert(
              id: 'e2',
              matchId: 'm1',
              eventType: 'yellow_card',
              playerId: 'p3',
              team: const Value('white'),
              eventTime: const Value('05:10'),
            ),
          );

      expect(await store.hasSession('s1'), isTrue);
      expect(await store.hasSession('s2'), isFalse);

      final history = await store.readSession('s1');
      expect(history, hasLength(1));

      final match = history.first;
      expect(match['id'], equals('m1'));
      expect(match['match_id'], equals('m1'));
      expect(match['date'], equals('2026-12-24T19:00:00.000Z'));
      expect(match['match_duration'], equals('08:05'));
      expect(match['scoreRed'], equals(2));
      expect(match['scoreWhite'], equals(1));

      final players = match['players'] as Map<String, dynamic>;
      final red = players['red'] as List<Map<String, dynamic>>;
      final white = players['white'] as List<Map<String, dynamic>>;
      expect(red.map((p) => p['id']).toList(), equals(['p1', 'p2']));
      expect(red[0], equals({'id': 'p1', 'name': 'Enzo', 'icon': 'icon_enzo.png'}));
      expect(white.map((p) => p['id']).toList(), equals(['p3', 'p4']));
      expect(white[0], equals({'id': 'p3', 'name': 'Bruno', 'icon': null}));
      expect(
        players['gk_red'],
        equals({'id': 'p5', 'name': 'Goleiro Red', 'icon': 'gk_r.png'}),
      );
      expect(
        players['gk_white'],
        equals({'id': 'p6', 'name': 'Goleiro White', 'icon': 'gk_w.png'}),
      );

      final events = match['events'] as List<Map<String, dynamic>>;
      expect(events, hasLength(2));
      expect(events[0], equals({
        'type': 'goal',
        'playerId': 'p1',
        'player': 'Enzo',
        'assistId': 'p2',
        'assist': 'Carlos',
        'team': 'Vermelho',
        'time': '02:30',
      }));
      expect(events[1], equals({
        'type': 'yellow_card',
        'playerId': 'p3',
        'player': 'Bruno',
        'assistId': '',
        'assist': '',
        'team': 'Branco',
        'time': '05:10',
      }));

      // Garante compatibilidade direta com FinishedMatchInfo.fromMap (usado em MatchScreen)
      final finishedInfo = FinishedMatchInfo.fromMap(match);
      expect(finishedInfo.id, equals('m1'));
      expect(finishedInfo.playerIds, equals({'p1', 'p2', 'p3', 'p4', 'p5', 'p6'}));
    });

    test('ordena múltiplas partidas por playedAt ascendente e isola por sessão', () async {
      await seedBaseData();

      await db.into(db.matches).insert(
            MatchesCompanion.insert(
              id: 'm-second',
              sessionId: 's1',
              groupId: 'g1',
              playedAt: '2026-12-24T19:20:00.000Z',
              scoreRed: const Value(1),
              scoreWhite: const Value(0),
            ),
          );
      await db.into(db.matches).insert(
            MatchesCompanion.insert(
              id: 'm-first',
              sessionId: 's1',
              groupId: 'g1',
              playedAt: '2026-12-24T19:00:00.000Z',
              scoreRed: const Value(0),
              scoreWhite: const Value(2),
            ),
          );
      await db.into(db.matches).insert(
            MatchesCompanion.insert(
              id: 'm-other-session',
              sessionId: 's2',
              groupId: 'g1',
              playedAt: '2026-12-25T19:00:00.000Z',
              scoreRed: const Value(3),
              scoreWhite: const Value(3),
            ),
          );

      final s1History = await store.readSession('s1');
      expect(s1History.map((m) => m['id']).toList(), equals(['m-first', 'm-second']));
      expect(s1History[0]['match_duration'], equals('00:00'));

      final s2History = await store.readSession('s2');
      expect(s2History.map((m) => m['id']).toList(), equals(['m-other-session']));
    });
  });
}
