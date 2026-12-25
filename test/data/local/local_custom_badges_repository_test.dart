import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_custom_badges_repository.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalCustomBadgesRepository repo;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalCustomBadgesRepository(db);
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedGroup(String groupId, {String name = 'Pelada Teste'}) async {
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: groupId,
            name: name,
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
  }

  group('LocalCustomBadgesRepository', () {
    test('grupo sem insígnias vs grupo salvo com lista vazia', () async {
      await seedGroup('group-absent');
      await seedGroup('group-empty');

      // Nunca salvo e sem registros
      expect(await repo.hasCustomBadges('group-absent'), isFalse);
      expect(await repo.getCustomBadges('group-absent'), isEmpty);

      // Salvo explicitamente com lista vazia
      await repo.saveCustomBadges('group-empty', []);
      expect(await repo.hasCustomBadges('group-empty'), isTrue);
      expect(await repo.getCustomBadges('group-empty'), isEmpty);
    });

    test('salvar e ler preserva lista, ordem e propriedades das insígnias', () async {
      await seedGroup('grp-1');

      final badges = [
        {
          'id': 'b-1',
          'title': 'Craque do Jogo',
          'desc': 'Melhor em campo',
          'icon': 'trophy.png',
          'created_at': '2026-12-24T10:00:00Z',
        },
        {
          'id': 'b-2',
          'title': 'Paredão',
          'desc': 'Fechou o gol',
          'icon': 'glove.png',
          'created_at': '2026-12-24T10:05:00Z',
        },
      ];

      await repo.saveCustomBadges('grp-1', badges);
      expect(await repo.hasCustomBadges('grp-1'), isTrue);

      final result = await repo.getCustomBadges('grp-1');
      expect(result, hasLength(2));
      expect(result[0], equals({
        'id': 'b-1',
        'title': 'Craque do Jogo',
        'desc': 'Melhor em campo',
        'icon': 'trophy.png',
        'created_at': '2026-12-24T10:00:00Z',
      }));
      expect(result[1], equals({
        'id': 'b-2',
        'title': 'Paredão',
        'desc': 'Fechou o gol',
        'icon': 'glove.png',
        'created_at': '2026-12-24T10:05:00Z',
      }));
    });

    test('salvar novamente substitui insígnias do grupo preservando a nova ordem sem afetar outro grupo', () async {
      await seedGroup('grp-1');
      await seedGroup('grp-2');

      await repo.saveCustomBadges('grp-1', [
        {'id': 'b-1', 'title': 'Primeiro', 'desc': 'D1', 'icon': 'i1.png'},
        {'id': 'b-2', 'title': 'Segundo', 'desc': 'D2', 'icon': 'i2.png'},
      ]);
      await repo.saveCustomBadges('grp-2', [
        {'id': 'b-other', 'title': 'Outro Grupo', 'desc': 'D0', 'icon': 'i0.png'},
      ]);

      // Substitui grp-1 com ordem invertida + novo item
      await repo.saveCustomBadges('grp-1', [
        {'id': 'b-2', 'title': 'Agora Primeiro', 'desc': 'D2b', 'icon': 'i2.png'},
        {'id': 'b-3', 'title': 'Novo Segundo', 'desc': 'D3', 'icon': 'i3.png'},
      ]);

      final grp1 = await repo.getCustomBadges('grp-1');
      expect(grp1.map((b) => b['id']).toList(), equals(['b-2', 'b-3']));
      expect(grp1[0]['title'], equals('Agora Primeiro'));
      expect(grp1[1]['title'], equals('Novo Segundo'));

      // Verifica sort_order persistido no banco
      final rows = await (db.select(db.customBadges)
            ..where((t) => t.groupId.equals('grp-1'))
            ..orderBy([(t) => OrderingTerm.asc(t.sortOrder)]))
          .get();
      expect(rows.map((r) => r.sortOrder).toList(), equals([0, 1]));

      // grp-2 intacto
      final grp2 = await repo.getCustomBadges('grp-2');
      expect(grp2, hasLength(1));
      expect(grp2.first['id'], equals('b-other'));
    });

    test('nova instância lê registros existentes no banco ordenados por sort_order', () async {
      await seedGroup('grp-db');

      // Insere direto no banco fora de ordem de sort_order
      await db.into(db.customBadges).insert(
            CustomBadgesCompanion.insert(
              id: 'b-second',
              groupId: 'grp-db',
              title: 'Segundo',
              desc: const Value('Desc 2'),
              icon: 'i2.png',
              sortOrder: const Value(2),
            ),
          );
      await db.into(db.customBadges).insert(
            CustomBadgesCompanion.insert(
              id: 'b-first',
              groupId: 'grp-db',
              title: 'Primeiro',
              desc: const Value('Desc 1'),
              icon: 'i1.png',
              sortOrder: const Value(0),
            ),
          );

      final freshRepo = LocalCustomBadgesRepository(db);
      expect(await freshRepo.hasCustomBadges('grp-db'), isTrue);

      final result = await freshRepo.getCustomBadges('grp-db');
      expect(result.map((b) => b['id']).toList(), equals(['b-first', 'b-second']));
      expect(result[0]['created_at'], isNull);
    });
  });
}
