import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_session_arrivals_repository.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalSessionArrivalsRepository repo;

  Future<void> seedBase() async {
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: 'g1',
            name: 'Grupo Teste',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    for (final id in ['p1', 'p2', 'p3']) {
      await db.into(db.players).insert(
            PlayersCompanion.insert(
              id: id,
              name: 'Jogador $id',
              createdAt: '2026-12-24T10:00:00Z',
            ),
          );
    }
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
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalSessionArrivalsRepository(db);
    await seedBase();
  });

  tearDown(() async {
    await db.close();
  });

  test('replaceArrivals e getArrivals preservam ordem, time, goleiro e desistiu', () async {
    await repo.replaceArrivals('s1', [
      {'id': 'p2', 'desistiu': false, 'team': 'red', 'is_goalkeeper': true},
      {'id': 'p1', 'desistiu': false, 'team': 'white', 'is_goalkeeper': false},
      {'id': 'p3', 'desistiu': true},
    ]);

    final arrivals = await repo.getArrivals('s1');
    expect(arrivals, hasLength(3));

    expect(arrivals[0]['player_id'], 'p2');
    expect(arrivals[0]['arrival_order'], 0);
    expect(arrivals[0]['team'], 'red');
    expect(arrivals[0]['is_goalkeeper'], isTrue);
    expect(arrivals[0]['desistiu'], isFalse);

    expect(arrivals[1]['player_id'], 'p1');
    expect(arrivals[1]['arrival_order'], 1);
    expect(arrivals[1]['team'], 'white');
    expect(arrivals[1]['is_goalkeeper'], isFalse);

    expect(arrivals[2]['player_id'], 'p3');
    expect(arrivals[2]['arrival_order'], 2);
    expect(arrivals[2]['desistiu'], isTrue);
    expect(arrivals[2]['team'], isNull);
    expect(arrivals[2]['is_goalkeeper'], isNull);
  });

  test('replaceArrivals substitui lista anterior e aceita lista vazia', () async {
    await repo.replaceArrivals('s1', [
      {'id': 'p1', 'desistiu': false},
      {'id': 'p2', 'desistiu': false},
    ]);
    expect(await repo.getArrivals('s1'), hasLength(2));

    await repo.replaceArrivals('s1', [
      {'id': 'p3', 'desistiu': false},
    ]);
    final afterReplace = await repo.getArrivals('s1');
    expect(afterReplace, hasLength(1));
    expect(afterReplace.single['player_id'], 'p3');

    await repo.replaceArrivals('s1', []);
    expect(await repo.getArrivals('s1'), isEmpty);
  });

  test('getPlayerIdsBySessions agrupa por sessão, mantém ordem e exclui desistentes', () async {
    expect(await repo.getPlayerIdsBySessions([]), isEmpty);

    await repo.replaceArrivals('s1', [
      {'id': 'p2', 'desistiu': false},
      {'id': 'p3', 'desistiu': true},
      {'id': 'p1', 'desistiu': false},
    ]);
    await repo.replaceArrivals('s2', [
      {'id': 'p3', 'desistiu': false},
    ]);

    final map = await repo.getPlayerIdsBySessions(['s1', 's2']);
    expect(map['s1'], ['p2', 'p1']);
    expect(map['s2'], ['p3']);
  });

  test('replaceArrivals faz rollback completo se falhar no meio da transação', () async {
    await repo.replaceArrivals('s1', [
      {'id': 'p1', 'desistiu': false, 'team': 'red'},
    ]);

    // Segundo jogador inexistente dispara violação de FK dentro da transação
    await expectLater(
      repo.replaceArrivals('s1', [
        {'id': 'p2', 'desistiu': false, 'team': 'white'},
        {'id': 'jogador-inexistente', 'desistiu': false, 'team': 'red'},
      ]),
      throwsA(isA<SqliteException>()),
    );

    // Lista anterior deve permanecer intacta
    final arrivals = await repo.getArrivals('s1');
    expect(arrivals, hasLength(1));
    expect(arrivals.single['player_id'], 'p1');
    expect(arrivals.single['team'], 'red');
  });
}
