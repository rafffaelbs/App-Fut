import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_players_repository.dart';
import 'package:app_do_fut/models/player_badge_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;
  late LocalPlayersRepository repo;

  setUp(() async {
    db = AppDatabase.forTesting(NativeDatabase.memory());
    repo = LocalPlayersRepository(db);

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
  });

  tearDown(() async {
    await db.close();
  });

  test('createGhostPlayer cria jogador fantasma e vínculo em group_members na mesma transação', () async {
    final created = await repo.createGhostPlayer(
      groupId: 'g1',
      name: '  João Silva  ',
      avatarUrl: 'assets/icons/avatar1.png',
      badges: const [
        PlayerBadgeModel(id: 'b1', icon: 'trophy', title: 'Artilheiro'),
      ],
    );

    expect(created.id, isNotEmpty);
    expect(created.name, 'João Silva');
    expect(created.isGhost, isTrue);
    expect(created.icon, 'assets/icons/avatar1.png');
    expect(created.manualBadges, hasLength(1));
    expect(created.manualBadges.first.title, 'Artilheiro');

    final members = await db.select(db.groupMembers).get();
    expect(members, hasLength(1));
    expect(members.first.groupId, 'g1');
    expect(members.first.playerId, created.id);
    expect(members.first.role, 'member');

    final byGroup = await repo.getPlayersByGroup('g1');
    expect(byGroup.map((p) => p.id).toList(), [created.id]);

    // Grupo vazio devolve lista vazia (sem vazar jogadores de g1)
    expect(await repo.getPlayersByGroup('g2'), isEmpty);
  });

  test('createGhostPlayer faz rollback completo quando group_members falha (FK inválida)', () async {
    await expectLater(
      () => repo.createGhostPlayer(
        groupId: 'grupo-inexistente',
        name: 'Órfão',
      ),
      throwsA(isA<SqliteException>()),
    );

    // Garante atomicidade: nenhum jogador órfão ficou na tabela players
    expect(await db.select(db.players).get(), isEmpty);
    expect(await db.select(db.groupMembers).get(), isEmpty);
  });

  test('getPlayerById retorna jogador ou null', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Lucas');
    final found = await repo.getPlayerById(p.id);
    expect(found?.name, 'Lucas');
    expect(await repo.getPlayerById('inexistente'), isNull);
  });

  test('updatePlayer atualiza nome, ícone e badges preservando demais colunas', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Carlos');
    await repo.setCommunityAttributes(
      groupId: 'g1',
      playerId: p.id,
      attributes: const CommunityAttributes(pac: 85, sho: 80),
    );
    await repo.setAdvancedStat(
      groupId: 'g1',
      playerId: p.id,
      patch: {'craque_mes_count': 2},
    );

    final updated = await repo.updatePlayer(
      p.copyWith(
        name: '  Carlos Eduardo  ',
        icon: 'avatar_novo.png',
        manualBadges: const [
          PlayerBadgeModel(icon: 'star', title: 'Lenda'),
        ],
      ),
      groupId: 'g1',
    );

    expect(updated.name, 'Carlos Eduardo');
    expect(updated.icon, 'avatar_novo.png');
    expect(updated.manualBadges, hasLength(1));
    expect(updated.manualBadges.first.title, 'Lenda');
    // Não sobrescreveu atributos da comunidade nem advanced_stats
    expect(updated.communityPac, 85);
    expect(updated.communitySho, 80);
    expect(updated.advancedStats['craque_mes_count'], 2);
  });

  test('updatePlayer lança exceção com mensagem esperada se jogador não existir', () async {
    const missing = PlayerModel(id: 'nao-existe', name: 'Fantasma');
    await expectLater(
      () => repo.updatePlayer(missing),
      throwsA(
        isA<Exception>().having(
          (e) => e.toString(),
          'message',
          contains('Jogador não encontrado'),
        ),
      ),
    );
  });

  test('setPlayerIcon e setGoalSound gravam e limpam corretamente', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Pedro');

    final withIcon = await repo.setPlayerIcon(
      playerId: p.id,
      iconPath: 'icons/p1.png',
    );
    expect(withIcon.icon, 'icons/p1.png');

    final clearedIcon = await repo.setPlayerIcon(
      playerId: p.id,
      iconPath: null,
    );
    expect(clearedIcon.icon, isNull);

    final withSound = await repo.setGoalSound(
      playerId: p.id,
      audioFileName: 'gol_pedro.mp3',
      groupId: 'g1',
    );
    expect(withSound.goalSoundUrl, 'gol_pedro.mp3');

    // String vazia limpa para null (espelha Supabase)
    final clearedByEmpty = await repo.setGoalSound(
      playerId: p.id,
      audioFileName: '',
      groupId: 'g1',
    );
    expect(clearedByEmpty.goalSoundUrl, isNull);
  });

  test('removePlayerFromGroup remove vínculo sem apagar registro de players', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Rafael');

    await repo.removePlayerFromGroup(groupId: 'g1', playerId: p.id);

    expect(await repo.getPlayersByGroup('g1'), isEmpty);
    expect(await repo.getPlayerById(p.id), isNotNull);
  });

  test('setNameEffect valida valores permitidos e atualiza/limpa', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Matheus');

    final gold = await repo.setNameEffect(
      groupId: 'g1',
      playerId: p.id,
      effect: 'gold',
    );
    expect(gold.nameEffect, 'gold');

    final cleared = await repo.setNameEffect(
      groupId: 'g1',
      playerId: p.id,
      effect: null,
    );
    expect(cleared.nameEffect, isNull);

    await expectLater(
      () => repo.setNameEffect(
        groupId: 'g1',
        playerId: p.id,
        effect: 'platinum',
      ),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          'Efeito de nome inválido: platinum',
        ),
      ),
    );
  });

  test('setMonthlyHighlight liga e desliga o destaque mensal', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Vitor');

    final on = await repo.setMonthlyHighlight(
      groupId: 'g1',
      playerId: p.id,
      value: true,
    );
    expect(on.monthlyHighlight, isTrue);

    final off = await repo.setMonthlyHighlight(
      groupId: 'g1',
      playerId: p.id,
      value: false,
    );
    expect(off.monthlyHighlight, isFalse);
  });

  test('setCommunityAttributes valida limites 0..100 e grava/limpa colunas', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'André');

    final updated = await repo.setCommunityAttributes(
      groupId: 'g1',
      playerId: p.id,
      attributes: const CommunityAttributes(
        pac: 90,
        sho: 85,
        pas: 82,
        dri: 88,
        def: 60,
        phy: 75,
        ratingOverride: 84.5,
      ),
    );
    expect(updated.communityPac, 90);
    expect(updated.communitySho, 85);
    expect(updated.communityPas, 82);
    expect(updated.communityDri, 88);
    expect(updated.communityDef, 60);
    expect(updated.communityPhy, 75);
    expect(updated.communityRatingOverride, 84.5);

    // Validação de atributo fora de 0..100
    await expectLater(
      () => repo.setCommunityAttributes(
        groupId: 'g1',
        playerId: p.id,
        attributes: const CommunityAttributes(pac: 101),
      ),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          'RIT deve estar entre 0 e 100.',
        ),
      ),
    );

    // Validação de override fora de 0..100
    await expectLater(
      () => repo.setCommunityAttributes(
        groupId: 'g1',
        playerId: p.id,
        attributes: const CommunityAttributes(ratingOverride: -1),
      ),
      throwsA(
        isA<ArgumentError>().having(
          (e) => e.message,
          'message',
          'A nota da comunidade (override) deve estar entre 0 e 100.',
        ),
      ),
    );
  });

  test('setAdvancedStat faz merge preservando chaves existentes e remove chaves nulas', () async {
    final p = await repo.createGhostPlayer(groupId: 'g1', name: 'Diego');

    final step1 = await repo.setAdvancedStat(
      groupId: 'g1',
      playerId: p.id,
      patch: {'name_effect_extra': 'fire', 'craque_mes_count': 3},
    );
    expect(step1.advancedStats, {
      'name_effect_extra': 'fire',
      'craque_mes_count': 3,
    });
    expect(step1.nameEffectFull, 'fire');

    final step2 = await repo.setAdvancedStat(
      groupId: 'g1',
      playerId: p.id,
      patch: {'name_effect_extra': null, 'bola_de_ouro': true},
    );
    expect(step2.advancedStats, {
      'craque_mes_count': 3,
      'bola_de_ouro': true,
    });
    expect(step2.advancedStats.containsKey('name_effect_extra'), isFalse);
  });
}
