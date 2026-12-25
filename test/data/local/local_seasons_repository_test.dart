import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_seasons_repository.dart';
import 'package:app_do_fut/models/season_model.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalSeasonsRepository repo;

  Future<void> seedGroup(String id, {String name = 'Grupo Teste'}) async {
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: id,
            name: name,
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
  }

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalSeasonsRepository(db);
    await seedGroup('g1', name: 'Grupo 1');
    await seedGroup('g2', name: 'Grupo 2');
  });

  tearDown(() async {
    await db.close();
  });

  test('createSeason cria temporada ativa com UUID e desativa a anterior do mesmo grupo', () async {
    final s1 = await repo.createSeason(
      groupId: 'g1',
      name: '  Temporada 2025  ',
      startDate: DateTime(2025, 1, 1),
      endDate: DateTime(2025, 12, 31),
      isActive: true,
    );
    final sOtherGroup = await repo.createSeason(
      groupId: 'g2',
      name: 'Temp G2',
      startDate: DateTime(2025, 1, 1),
      endDate: DateTime(2025, 12, 31),
      isActive: true,
    );

    expect(s1.id, isNotEmpty);
    expect(s1.name, 'Temporada 2025');
    expect(s1.isActive, isTrue);
    expect(s1.startDate, DateTime(2025, 1, 1));
    expect(s1.endDate, DateTime(2025, 12, 31));

    final s2 = await repo.createSeason(
      groupId: 'g1',
      name: 'Temporada 2026',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 12, 31),
      isActive: true,
    );

    final currentG1 = await repo.getCurrentSeason('g1');
    expect(currentG1?.id, s2.id);

    final listG1 = await repo.getSeasons('g1');
    expect(listG1.map((s) => s.id).toList(), [s2.id, s1.id]);
    expect(listG1.first.isActive, isTrue);
    expect(listG1.last.isActive, isFalse);

    // Temporada ativa de outro grupo não é afetada
    final currentG2 = await repo.getCurrentSeason('g2');
    expect(currentG2?.id, sOtherGroup.id);
  });

  test('createSeason com isActive=false preserva temporada ativa atual e aceita datas nulas', () async {
    final active = await repo.createSeason(
      groupId: 'g1',
      name: 'Ativa',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 12, 31),
      isActive: true,
    );

    final inactive = await repo.createSeason(
      groupId: 'g1',
      name: 'Arquivo sem datas',
      isActive: false,
    );

    expect(inactive.isActive, isFalse);
    expect(inactive.startDate, isNull);
    expect(inactive.endDate, isNull);

    final current = await repo.getCurrentSeason('g1');
    expect(current?.id, active.id);
  });

  test('getSeasons ordena ativa primeiro e depois start_date decrescente', () async {
    final s2024 = await repo.createSeason(
      groupId: 'g1',
      name: '2024',
      startDate: DateTime(2024, 1, 1),
      endDate: DateTime(2024, 12, 31),
      isActive: false,
    );
    final s2026 = await repo.createSeason(
      groupId: 'g1',
      name: '2026',
      startDate: DateTime(2026, 1, 1),
      endDate: DateTime(2026, 12, 31),
      isActive: false,
    );
    final s2025Active = await repo.createSeason(
      groupId: 'g1',
      name: '2025 Ativa',
      startDate: DateTime(2025, 1, 1),
      endDate: DateTime(2025, 12, 31),
      isActive: true,
    );

    final seasons = await repo.getSeasons('g1');
    expect(seasons.map((s) => s.id).toList(), [s2025Active.id, s2026.id, s2024.id]);
  });

  test('getCurrentSeason retorna null quando não há temporada ativa', () async {
    expect(await repo.getCurrentSeason('g1'), isNull);

    await repo.createSeason(
      groupId: 'g1',
      name: 'Inativa',
      isActive: false,
    );
    expect(await repo.getCurrentSeason('g1'), isNull);
  });

  test('updateSeason atualiza campos e desativa demais quando marcada ativa', () async {
    final s1 = await repo.createSeason(
      groupId: 'g1',
      name: 'Temp 1',
      startDate: DateTime(2025, 1, 1),
      endDate: DateTime(2025, 6, 30),
      isActive: true,
    );
    final s2 = await repo.createSeason(
      groupId: 'g1',
      name: 'Temp 2',
      startDate: DateTime(2025, 7, 1),
      endDate: DateTime(2025, 12, 31),
      isActive: false,
    );

    final updated = await repo.updateSeason(
      s2.copyWith(
        name: 'Temp 2 Editada',
        endDate: DateTime(2026, 1, 15),
        isActive: true,
      ),
    );

    expect(updated.name, 'Temp 2 Editada');
    expect(updated.endDate, DateTime(2026, 1, 15));
    expect(updated.isActive, isTrue);

    final current = await repo.getCurrentSeason('g1');
    expect(current?.id, s2.id);

    final all = await repo.getSeasons('g1');
    final reloadedS1 = all.firstWhere((s) => s.id == s1.id);
    expect(reloadedS1.isActive, isFalse);
  });

  test('updateSeason lança exceção se temporada não existir', () async {
    const ghost = SeasonModel(
      id: 'inexistente',
      groupId: 'g1',
      name: 'Fantasma',
      isActive: false,
    );

    await expectLater(
      () => repo.updateSeason(ghost),
      throwsA(isA<Exception>()),
    );
  });

  test('deleteSeason apaga apenas a temporada do grupo informado', () async {
    final s1 = await repo.createSeason(groupId: 'g1', name: 'Temp G1');
    final s2 = await repo.createSeason(groupId: 'g2', name: 'Temp G2');

    // Tentar apagar s2 passando groupId errado não apaga s2
    await repo.deleteSeason(groupId: 'g1', seasonId: s2.id);
    expect(await repo.getSeasons('g2'), hasLength(1));

    await repo.deleteSeason(groupId: 'g1', seasonId: s1.id);
    expect(await repo.getSeasons('g1'), isEmpty);
  });

  test('createSeason falha em grupo inexistente sem deixar resíduos', () async {
    await expectLater(
      () => repo.createSeason(
        groupId: 'grupo-que-nao-existe',
        name: 'Invalida',
      ),
      throwsA(isA<SqliteException>()),
    );

    expect(await db.select(db.seasons).get(), isEmpty);
  });
}
