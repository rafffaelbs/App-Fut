import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_groups_repository.dart';
import 'package:app_do_fut/models/group_member_model.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalGroupsRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalGroupsRepository(
      db,
      currentUserIdProvider: () => 'owner-local-1',
    );
  });

  tearDown(() async {
    await db.close();
  });

  test('lastLoadFromCache é sempre false', () async {
    expect(repo.lastLoadFromCache, isFalse);
    await repo.getMyGroups();
    expect(repo.lastLoadFromCache, isFalse);
  });

  test(
    'createGroup grava group, player dono, group_members (admin) e temporada inicial em uma transação',
    () async {
      final group = await repo.createGroup(
        name: '  Pelada de Quinta  ',
        adminPlayerName: '  Enzo  ',
      );

      expect(group.id, isNotEmpty);
      expect(group.name, 'Pelada de Quinta');
      expect(group.creatorId, 'owner-local-1');
      expect(group.inviteCode, isNotNull);
      expect(group.inviteCode!.length, 6);
      expect(group.createdAt, isNotNull);

      final groups = await db.select(db.groups).get();
      expect(groups, hasLength(1));
      expect(groups.single.id, group.id);

      final players = await db.select(db.players).get();
      expect(players, hasLength(1));
      expect(players.single.name, 'Enzo');
      expect(players.single.creatorId, 'owner-local-1');

      final members = await db.select(db.groupMembers).get();
      expect(members, hasLength(1));
      expect(members.single.groupId, group.id);
      expect(members.single.playerId, players.single.id);
      expect(members.single.role, GroupMemberModel.roleAdmin);

      final seasons = await db.select(db.seasons).get();
      expect(seasons, hasLength(1));
      expect(seasons.single.groupId, group.id);
      expect(seasons.single.name, 'Temporada 1');
      expect(seasons.single.isActive, isTrue);
      expect(seasons.single.isPreSeason, isFalse);
      expect(DateTime.tryParse(seasons.single.startDate), isNotNull);
      expect(DateTime.tryParse(seasons.single.endDate), isNotNull);
    },
  );

  test(
    'createGroup usa nome padrão Administrador e reutiliza jogador dono em grupos subsequentes',
    () async {
      final g1 = await repo.createGroup(name: 'Grupo 1');
      final g2 = await repo.createGroup(name: 'Grupo 2', adminPlayerName: 'Outro');

      final players = await db.select(db.players).get();
      expect(players, hasLength(1));
      expect(players.single.name, 'Administrador');

      final members = await db.select(db.groupMembers).get();
      expect(members, hasLength(2));
      expect(members.every((m) => m.playerId == players.single.id), isTrue);
      expect(members.every((m) => m.role == 'admin'), isTrue);

      final myGroups = await repo.getMyGroups();
      expect(myGroups.map((g) => g.id).toList(), [g1.id, g2.id]);
    },
  );

  test('updateGroup atualiza o nome do grupo com trim', () async {
    final created = await repo.createGroup(name: 'Nome Antigo');
    final updated = await repo.updateGroup(
      created.copyWith(name: '  Nome Novo  '),
    );

    expect(updated.id, created.id);
    expect(updated.name, 'Nome Novo');

    final loaded = await repo.getMyGroups();
    expect(loaded.single.name, 'Nome Novo');
  });

  test(
    'deleteGroup remove o grupo e limpa tabelas relacionadas mesmo com sessões e pré-temporadas',
    () async {
      final group = await repo.createGroup(name: 'Grupo Para Excluir');
      final mainSeason = (await db.select(db.seasons).get()).single;

      // Adiciona pré-temporada referenciando temporada principal e sessão referenciando temporada
      await db.into(db.seasons).insert(
            SeasonsCompanion.insert(
              id: 'pre-season-1',
              groupId: group.id,
              name: 'Pré-temporada',
              startDate: '2026-01-01',
              endDate: '2026-01-31',
              isPreSeason: const Value(true),
              parentSeasonId: Value(mainSeason.id),
              isActive: const Value(false),
            ),
          );
      await db.into(db.sessions).insert(
            SessionsCompanion.insert(
              id: 'sess-1',
              groupId: group.id,
              seasonId: Value(mainSeason.id),
              title: 'Pelada #1',
              sessionDate: '2026-12-24',
            ),
          );

      await repo.deleteGroup(group.id);

      expect(await repo.getMyGroups(), isEmpty);
      expect(await db.select(db.groupMembers).get(), isEmpty);
      expect(await db.select(db.seasons).get(), isEmpty);
      expect(await db.select(db.sessions).get(), isEmpty);
    },
  );

  test(
    'createGroup faz rollback completo quando falha no meio da transação',
    () async {
      await db.customStatement('''
        CREATE TRIGGER fail_season_insert
        BEFORE INSERT ON seasons
        BEGIN
          SELECT RAISE(ABORT, 'Falha simulada ao criar temporada inicial');
        END;
      ''');

      await expectLater(
        repo.createGroup(
          name: 'Grupo Que Falharia',
          adminPlayerName: 'Dono Novo',
        ),
        throwsA(isA<SqliteException>()),
      );

      // Nada pode ter ficado gravado pela metade em nenhuma das tabelas
      expect(await db.select(db.groups).get(), isEmpty);
      expect(await db.select(db.players).get(), isEmpty);
      expect(await db.select(db.groupMembers).get(), isEmpty);
      expect(await db.select(db.seasons).get(), isEmpty);
    },
  );
}
