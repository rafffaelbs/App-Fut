import 'package:app_do_fut/data/local/app_database.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase db;

  setUp(() {
    db = AppDatabase.forTesting(NativeDatabase.memory());
  });

  tearDown(() async {
    await db.close();
  });

  Future<void> seedGroupAndPlayer({
    String groupId = 'g1',
    String playerId = 'p1',
  }) async {
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: groupId,
            name: 'Pelada Teste',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    await db.into(db.players).insert(
          PlayersCompanion.insert(
            id: playerId,
            name: 'Jogador 1',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
  }

  test('abre com PRAGMA user_version == 4 e PRAGMA foreign_keys == 1', () async {
    final userVersionRow = await db.customSelect('PRAGMA user_version').getSingle();
    final foreignKeysRow = await db.customSelect('PRAGMA foreign_keys').getSingle();

    expect(userVersionRow.read<int>('user_version'), 4);
    expect(foreignKeysRow.read<int>('foreign_keys'), 1);
  });

  test('cria exatamente as 12 tabelas esperadas (sem rating_history nem group_action_logs)', () async {
    final rows = await db.customSelect(
      "SELECT name FROM sqlite_master WHERE type = 'table' AND name NOT LIKE 'sqlite_%'",
    ).get();

    final tableNames = rows.map((r) => r.read<String>('name')).toSet();
    expect(
      tableNames,
      equals({
        'groups',
        'group_members',
        'players',
        'seasons',
        'sessions',
        'session_arrivals',
        'matches',
        'match_lineups',
        'match_events',
        'custom_badges',
        'player_photos',
        'session_payments',
      }),
    );
    expect(tableNames.contains('rating_history'), isFalse);
    expect(tableNames.contains('group_action_logs'), isFalse);
  });

  test('insere e le uma linha em cada uma das 10 tabelas verificando defaults', () async {
    // 1. groups
    await db.into(db.groups).insert(
          GroupsCompanion.insert(
            id: 'g1',
            name: 'Fut do Bairro',
            createdAt: '2026-12-24T10:00:00Z',
          ),
        );
    final group = await (db.select(db.groups)..where((t) => t.id.equals('g1'))).getSingle();
    expect(group.name, 'Fut do Bairro');
    expect(group.requireGk, isFalse);
    expect(group.showTacticalPitch, isTrue);
    expect(group.syncCode, isNull);
    expect(group.creatorId, isNull);
    expect(group.inviteCode, isNull);

    // 2. players
    await db.into(db.players).insert(
          PlayersCompanion.insert(
            id: 'p1',
            name: 'Carlos',
            createdAt: '2026-12-24T10:00:00Z',
            advancedStats: const Value('{"streak":3}'),
            manualBadges: const Value('[{"id":"b1"}]'),
            nameEffect: const Value('gold'),
            communityPac: const Value(80),
            communityRatingOverride: const Value(88.5),
          ),
        );
    await db.into(db.players).insert(
          PlayersCompanion.insert(
            id: 'p2',
            name: 'Bruno',
            createdAt: '2026-12-24T10:01:00Z',
          ),
        );
    final player = await (db.select(db.players)..where((t) => t.id.equals('p1'))).getSingle();
    expect(player.name, 'Carlos');
    expect(player.rating, 6.5);
    expect(player.totalGames, 0);
    expect(player.monthlyHighlight, isFalse);
    expect(player.goldenBall, isFalse);
    expect(player.monthlyStarCount, 0);
    expect(player.advancedStats, '{"streak":3}');
    expect(player.manualBadges, '[{"id":"b1"}]');
    expect(player.nameEffect, 'gold');
    expect(player.communityPac, 80);
    expect(player.communityRatingOverride, 88.5);

    // 3. group_members
    await db.into(db.groupMembers).insert(
          GroupMembersCompanion.insert(
            id: 'gm1',
            groupId: 'g1',
            playerId: 'p1',
            joinedAt: '2026-12-24T10:02:00Z',
          ),
        );
    final member = await (db.select(db.groupMembers)..where((t) => t.id.equals('gm1'))).getSingle();
    expect(member.role, 'member');
    expect(member.groupId, 'g1');
    expect(member.playerId, 'p1');

    // 4. seasons
    await db.into(db.seasons).insert(
          SeasonsCompanion.insert(
            id: 'sea1',
            groupId: 'g1',
            name: 'Temporada 2026',
            startDate: '2026-01-01',
            endDate: '2026-12-31',
          ),
        );
    final season = await (db.select(db.seasons)..where((t) => t.id.equals('sea1'))).getSingle();
    expect(season.name, 'Temporada 2026');
    expect(season.isPreSeason, isFalse);
    expect(season.isActive, isTrue);
    expect(season.parentSeasonId, isNull);

    // 5. sessions
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            id: 'ses1',
            groupId: 'g1',
            seasonId: const Value('sea1'),
            title: 'Pelada de Sabado',
            sessionDate: '2026-12-24',
          ),
        );
    final session = await (db.select(db.sessions)..where((t) => t.id.equals('ses1'))).getSingle();
    expect(session.title, 'Pelada de Sabado');
    expect(session.draftMode, isFalse);
    expect(session.isRunning, isFalse);
    expect(session.isOvertime, isFalse);
    expect(session.secondsPlayed, 0);
    expect(session.scoreRed, 0);
    expect(session.scoreWhite, 0);
    expect(session.redStreak, 0);
    expect(session.whiteStreak, 0);

    // 6. session_arrivals
    await db.into(db.sessionArrivals).insert(
          SessionArrivalsCompanion.insert(
            id: 'sa1',
            sessionId: 'ses1',
            playerId: 'p1',
            updatedAt: '2026-12-24T10:05:00Z',
            team: const Value('red'),
            isGoalkeeper: const Value(false),
          ),
        );
    final arrival = await (db.select(db.sessionArrivals)..where((t) => t.id.equals('sa1'))).getSingle();
    expect(arrival.arrivalOrder, 0);
    expect(arrival.desistiu, isFalse);
    expect(arrival.team, 'red');

    // 7. matches
    await db.into(db.matches).insert(
          MatchesCompanion.insert(
            id: 'm1',
            sessionId: 'ses1',
            groupId: 'g1',
            playedAt: '2026-12-24T11:00:00Z',
          ),
        );
    final match = await (db.select(db.matches)..where((t) => t.id.equals('m1'))).getSingle();
    expect(match.scoreRed, 0);
    expect(match.scoreWhite, 0);
    expect(match.durationSeconds, isNull);

    // 8. match_lineups
    await db.into(db.matchLineups).insert(
          MatchLineupsCompanion.insert(
            id: 'ml1',
            matchId: 'm1',
            playerId: 'p1',
            team: 'red',
            isGoalkeeper: const Value(false),
            ratingSnapshot: const Value(7.2),
            totalGamesSnapshot: const Value(10),
          ),
        );
    final lineup = await (db.select(db.matchLineups)..where((t) => t.id.equals('ml1'))).getSingle();
    expect(lineup.team, 'red');
    expect(lineup.ratingSnapshot, 7.2);
    expect(lineup.totalGamesSnapshot, 10);

    // 9. match_events
    await db.into(db.matchEvents).insert(
          MatchEventsCompanion.insert(
            id: 'me1',
            matchId: 'm1',
            eventType: 'goal',
            playerId: 'p1',
            assistPlayerId: const Value('p2'),
            team: const Value('red'),
            eventTime: const Value('05:30'),
          ),
        );
    final event = await (db.select(db.matchEvents)..where((t) => t.id.equals('me1'))).getSingle();
    expect(event.eventType, 'goal');
    expect(event.assistPlayerId, 'p2');
    expect(event.eventTime, '05:30');

    // 10. custom_badges
    await db.into(db.customBadges).insert(
          CustomBadgesCompanion.insert(
            id: 'cb1',
            groupId: 'g1',
            title: 'Artilheiro',
            icon: 'trophy',
          ),
        );
    final badge = await (db.select(db.customBadges)..where((t) => t.id.equals('cb1'))).getSingle();
    expect(badge.title, 'Artilheiro');
    expect(badge.desc, '');
    expect(badge.sortOrder, 0);
    expect(badge.createdAt, isNull);
  });

  test('apagar uma match remove match_lineups e match_events em cascata sem orfaos', () async {
    await seedGroupAndPlayer();
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            id: 'ses1',
            groupId: 'g1',
            title: 'Pelada 1',
            sessionDate: '2026-12-24',
          ),
        );
    await db.into(db.matches).insert(
          MatchesCompanion.insert(
            id: 'm1',
            sessionId: 'ses1',
            groupId: 'g1',
            playedAt: '2026-12-24T11:00:00Z',
            scoreRed: const Value(2),
            scoreWhite: const Value(1),
          ),
        );
    await db.into(db.matchLineups).insert(
          MatchLineupsCompanion.insert(
            id: 'ml1',
            matchId: 'm1',
            playerId: 'p1',
            team: 'red',
          ),
        );
    await db.into(db.matchEvents).insert(
          MatchEventsCompanion.insert(
            id: 'me1',
            matchId: 'm1',
            eventType: 'goal',
            playerId: 'p1',
            team: const Value('red'),
          ),
        );

    expect(await db.select(db.matchLineups).get(), hasLength(1));
    expect(await db.select(db.matchEvents).get(), hasLength(1));

    await (db.delete(db.matches)..where((t) => t.id.equals('m1'))).go();

    expect(await db.select(db.matches).get(), isEmpty);
    expect(await db.select(db.matchLineups).get(), isEmpty);
    expect(await db.select(db.matchEvents).get(), isEmpty);
  });

  test('violacao de FK falha', () async {
    await expectLater(
      () => db.into(db.seasons).insert(
            SeasonsCompanion.insert(
              id: 'sea-orphan',
              groupId: 'grupo-inexistente',
              name: 'Orfa',
              startDate: '2026-01-01',
              endDate: '2026-12-31',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    await seedGroupAndPlayer();
    await expectLater(
      () => db.into(db.matchEvents).insert(
            MatchEventsCompanion.insert(
              id: 'me-orphan',
              matchId: 'match-inexistente',
              eventType: 'goal',
              playerId: 'p1',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });

  test('violacoes de CHECK e UNIQUE falham', () async {
    await seedGroupAndPlayer();

    // CHECK em group_members.role
    await expectLater(
      () => db.into(db.groupMembers).insert(
            GroupMembersCompanion.insert(
              id: 'gm-bad-role',
              groupId: 'g1',
              playerId: 'p1',
              role: const Value('owner'),
              joinedAt: '2026-12-24T10:00:00Z',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // UNIQUE(group_id, player_id) em group_members
    await db.into(db.groupMembers).insert(
          GroupMembersCompanion.insert(
            id: 'gm-ok',
            groupId: 'g1',
            playerId: 'p1',
            joinedAt: '2026-12-24T10:00:00Z',
          ),
        );
    await expectLater(
      () => db.into(db.groupMembers).insert(
            GroupMembersCompanion.insert(
              id: 'gm-dup',
              groupId: 'g1',
              playerId: 'p1',
              joinedAt: '2026-12-24T10:01:00Z',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // CHECK em players.name_effect
    await expectLater(
      () => db.into(db.players).insert(
            PlayersCompanion.insert(
              id: 'p-bad-effect',
              name: 'Invalido',
              createdAt: '2026-12-24T10:00:00Z',
              nameEffect: const Value('platinum'),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // CHECK em players.monthly_star_count (0..6)
    await expectLater(
      () => db.into(db.players).insert(
            PlayersCompanion.insert(
              id: 'p-bad-stars',
              name: 'Invalido',
              createdAt: '2026-12-24T10:00:00Z',
              monthlyStarCount: const Value(7),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // CHECK em players.community_pac (0..100)
    await expectLater(
      () => db.into(db.players).insert(
            PlayersCompanion.insert(
              id: 'p-bad-pac',
              name: 'Invalido',
              createdAt: '2026-12-24T10:00:00Z',
              communityPac: const Value(101),
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // CHECK em match_events.event_type
    await db.into(db.sessions).insert(
          SessionsCompanion.insert(
            id: 'ses1',
            groupId: 'g1',
            title: 'Pelada',
            sessionDate: '2026-12-24',
          ),
        );
    await db.into(db.matches).insert(
          MatchesCompanion.insert(
            id: 'm1',
            sessionId: 'ses1',
            groupId: 'g1',
            playedAt: '2026-12-24T11:00:00Z',
          ),
        );
    await expectLater(
      () => db.into(db.matchEvents).insert(
            MatchEventsCompanion.insert(
              id: 'me-bad-type',
              matchId: 'm1',
              eventType: 'foul',
              playerId: 'p1',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );

    // CHECK em match_lineups.team
    await expectLater(
      () => db.into(db.matchLineups).insert(
            MatchLineupsCompanion.insert(
              id: 'ml-bad-team',
              matchId: 'm1',
              playerId: 'p1',
              team: 'blue',
            ),
          ),
      throwsA(isA<SqliteException>()),
    );
  });
}
