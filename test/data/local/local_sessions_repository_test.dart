import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_sessions_repository.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalSessionsRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalSessionsRepository(db);

    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: 'g1',
            name: 'Grupo 1',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: 'g2',
            name: 'Grupo 2',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    await db.into(db.seasons).insert(
          SeasonsCompanion.insert(
            id: 'sea1',
            groupId: 'g1',
            name: 'Temporada 2026',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
          ),
        );
  });

  tearDown(() async {
    await db.close();
  });

  test('createSession, getSessionById e getCachedSession preservam todos os campos', () async {
    final created = await repo.createSession(
      SessionModel(
        id: 'ses-1',
        groupId: 'g1',
        seasonId: 'sea1',
        title: 'Pelada de Quarta',
        sessionDate: DateTime(2026, 12, 24),
        status: SessionModel.statusInProgress,
        durationMinutes: 10,
        winLimit: 3,
        playerCount: 6,
        streakAction: 'stay',
        draftMode: true,
      ),
    );

    expect(created.id, 'ses-1');
    expect(created.groupId, 'g1');
    expect(created.seasonId, 'sea1');
    expect(created.title, 'Pelada de Quarta');
    expect(created.sessionDate, DateTime(2026, 12, 24));
    expect(created.status, SessionModel.statusInProgress);
    expect(created.durationMinutes, 10);
    expect(created.winLimit, 3);
    expect(created.playerCount, 6);
    expect(created.streakAction, 'stay');
    expect(created.draftMode, isTrue);

    final byId = await repo.getSessionById('ses-1');
    final cached = await repo.getCachedSession('ses-1');
    expect(byId?.title, 'Pelada de Quarta');
    expect(cached?.id, 'ses-1');
    expect(await repo.getSessionById('nao-existe'), isNull);
    expect(await repo.getCachedSession('nao-existe'), isNull);
  });

  test('createSession gera UUID quando id vier vazio', () async {
    final created = await repo.createSession(
      SessionModel(
        id: '',
        groupId: 'g1',
        title: 'Sem ID previo',
        sessionDate: DateTime(2026, 12, 20),
      ),
    );

    expect(created.id, isNotEmpty);
    final loaded = await repo.getSessionById(created.id);
    expect(loaded?.title, 'Sem ID previo');
  });

  test('getSessionsByGroup filtra por grupo e ordena por session_date decrescente', () async {
    await repo.createSession(
      SessionModel(
        id: 's-old',
        groupId: 'g1',
        title: 'Antiga',
        sessionDate: DateTime(2026, 10, 1),
      ),
    );
    await repo.createSession(
      SessionModel(
        id: 's-new',
        groupId: 'g1',
        title: 'Nova',
        sessionDate: DateTime(2026, 12, 24),
      ),
    );
    await repo.createSession(
      SessionModel(
        id: 's-mid',
        groupId: 'g1',
        title: 'Meio',
        sessionDate: DateTime(2026, 11, 15),
      ),
    );
    await repo.createSession(
      SessionModel(
        id: 's-g2',
        groupId: 'g2',
        title: 'Outro grupo',
        sessionDate: DateTime(2026, 12, 25),
      ),
    );

    final listG1 = await repo.getSessionsByGroup('g1');
    expect(listG1.map((s) => s.id).toList(), ['s-new', 's-mid', 's-old']);

    final listG2 = await repo.getSessionsByGroup('g2');
    expect(listG2.map((s) => s.id).toList(), ['s-g2']);
  });

  test('updateRuntimeState e getRuntimeState atualizam incrementalmente sem afetar configuracao', () async {
    await repo.createSession(
      SessionModel(
        id: 'ses-live',
        groupId: 'g1',
        title: 'Ao Vivo',
        sessionDate: DateTime(2026, 12, 24),
        status: SessionModel.statusInProgress,
        durationMinutes: 8,
        winLimit: 2,
      ),
    );

    expect(await repo.getRuntimeState('nao-existe'), isNull);

    final initial = await repo.getRuntimeState('ses-live');
    expect(initial, isNotNull);
    expect(
      initial!.keys.toSet(),
      equals({
        'seconds_played',
        'is_running',
        'score_red',
        'score_white',
        'red_streak',
        'white_streak',
        'is_overtime',
        'started_at',
      }),
    );
    expect(initial['seconds_played'], 0);
    expect(initial['is_running'], isFalse);
    expect(initial['started_at'], isNull);

    final startedAt = DateTime.utc(2026, 12, 24, 20, 0, 0);
    await repo.updateRuntimeState(
      'ses-live',
      isRunning: true,
      secondsPlayed: 125,
      scoreRed: 2,
      scoreWhite: 1,
      redStreak: 1,
      whiteStreak: 0,
      isOvertime: true,
      startedAt: startedAt,
      status: SessionModel.statusFinished,
    );

    // Chamada vazia é no-op e não zera nada
    await repo.updateRuntimeState('ses-live');

    final runtime = await repo.getRuntimeState('ses-live');
    expect(runtime, {
      'seconds_played': 125,
      'is_running': true,
      'score_red': 2,
      'score_white': 1,
      'red_streak': 1,
      'white_streak': 0,
      'is_overtime': true,
      'started_at': startedAt.toIso8601String(),
    });

    final reloaded = await repo.getSessionById('ses-live');
    expect(reloaded?.title, 'Ao Vivo');
    expect(reloaded?.status, SessionModel.statusFinished);
    expect(reloaded?.durationMinutes, 8);
  });

  test('updateSession atualiza configuracao preservando runtime state', () async {
    final s = await repo.createSession(
      SessionModel(
        id: 'ses-upd',
        groupId: 'g1',
        title: 'Original',
        sessionDate: DateTime(2026, 12, 24),
        durationMinutes: 7,
      ),
    );

    await repo.updateRuntimeState('ses-upd', scoreRed: 3, secondsPlayed: 200);

    final updated = await repo.updateSession(
      s.copyWith(title: 'Editada', durationMinutes: 12, winLimit: 4),
    );
    expect(updated.title, 'Editada');
    expect(updated.durationMinutes, 12);
    expect(updated.winLimit, 4);

    // Runtime state não foi sobrescrito pelo updateSession
    final runtime = await repo.getRuntimeState('ses-upd');
    expect(runtime?['score_red'], 3);
    expect(runtime?['seconds_played'], 200);
  });

  test('updateSession lança exceção quando sessão não existe', () async {
    final missing = SessionModel(
      id: 'inexistente',
      groupId: 'g1',
      title: 'X',
      sessionDate: DateTime(2026, 12, 24),
    );
    await expectLater(
      () => repo.updateSession(missing),
      throwsA(isA<Exception>()),
    );
  });

  test('deleteSession remove sessão e apaga partidas vinculadas em cascata', () async {
    await repo.createSession(
      SessionModel(
        id: 'ses-del',
        groupId: 'g1',
        title: 'Para apagar',
        sessionDate: DateTime(2026, 12, 24),
      ),
    );
    await db.into(db.matches).insert(
          MatchesCompanion.insert(
            id: 'm1',
            sessionId: 'ses-del',
            groupId: 'g1',
            playedAt: '2026-12-24T21:00:00Z',
          ),
        );

    await repo.deleteSession('ses-del');

    expect(await repo.getSessionById('ses-del'), isNull);
    expect(await db.select(db.matches).get(), isEmpty);
  });
}
