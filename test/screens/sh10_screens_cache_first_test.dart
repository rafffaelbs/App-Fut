import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/matches_repository.dart';
import 'package:app_do_fut/domain/repositories/players_repository.dart';
import 'package:app_do_fut/domain/repositories/seasons_repository.dart';
import 'package:app_do_fut/domain/repositories/sessions_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_badge_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/season_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/player_comparison_screen.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:app_do_fut/screens/season_stats_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import '../helpers/test_app_services.dart';

class _ControlledSessionsRepository implements SessionsRepository {
  final List<SessionModel>? cachedSessions;
  final Future<List<SessionModel>> Function(String groupId) onFetchGroup;

  _ControlledSessionsRepository({
    this.cachedSessions,
    required this.onFetchGroup,
  });

  @override
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId) async =>
      cachedSessions;

  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) =>
      onFetchGroup(groupId);

  @override
  Future<SessionModel?> getCachedSession(String sessionId) async => null;

  @override
  Future<SessionModel?> getSessionById(String sessionId) async => null;

  @override
  Future<SessionModel> createSession(SessionModel session) async => session;

  @override
  Future<SessionModel> updateSession(SessionModel session) async => session;

  @override
  Future<void> deleteSession(String sessionId) async {}

  @override
  Future<Map<String, dynamic>?> getRuntimeState(String sessionId) async => null;

  @override
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  ) async {}

  @override
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId) async => null;

  @override
  Future<void> updateRuntimeState(
    String sessionId, {
    bool? isRunning,
    int? secondsPlayed,
    int? scoreRed,
    int? scoreWhite,
    int? redStreak,
    int? whiteStreak,
    bool? isOvertime,
    DateTime? startedAt,
    String? status,
  }) async {}
}

class _ControlledPlayersRepository implements PlayersRepository {
  final List<PlayerModel>? cachedPlayers;
  final Future<List<PlayerModel>> Function(String groupId) onFetchGroup;

  _ControlledPlayersRepository({
    this.cachedPlayers,
    required this.onFetchGroup,
  });

  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async =>
      cachedPlayers;

  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) =>
      onFetchGroup(groupId);

  @override
  Future<PlayerModel?> getPlayerById(String playerId) async => null;

  @override
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) =>
      throw UnimplementedError();

  @override
  Future<void> removePlayerFromGroup({
    required String groupId,
    required String playerId,
  }) async {}

  @override
  Future<PlayerModel> setAdvancedStat({
    required String groupId,
    required String playerId,
    required Map<String, dynamic> patch,
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> setCommunityAttributes({
    required String groupId,
    required String playerId,
    required CommunityAttributes attributes,
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> setGoalSound({
    required String playerId,
    required String? audioFileName,
    String? groupId,
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> setMonthlyHighlight({
    required String groupId,
    required String playerId,
    required bool value,
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> setNameEffect({
    required String groupId,
    required String playerId,
    required String? effect,
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> setPlayerIcon({
    required String playerId,
    required String? iconPath,
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel> updatePlayer(PlayerModel player, {String? groupId}) =>
      throw UnimplementedError();
}

class _ControlledMatchesRepository implements MatchesRepository {
  final List<MatchModel>? cachedMatches;
  final Future<List<MatchModel>> Function(String groupId) onFetchGroup;

  _ControlledMatchesRepository({
    this.cachedMatches,
    required this.onFetchGroup,
  });

  @override
  bool get lastLoadFromCache => false;

  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async =>
      cachedMatches;

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) =>
      onFetchGroup(groupId);

  @override
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId) async =>
      null;

  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(String sessionId) =>
      getMatchesBySession(sessionId);

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async =>
      const [];

  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {}

  @override
  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,
    List<MatchLineupModel>? lineups,
  }) =>
      throw UnimplementedError();

  @override
  Future<void> deleteMatch(String matchId) async {}
}

class _ControlledSeasonsRepository implements SeasonsRepository {
  final List<SeasonModel>? cachedSeasons;
  final Future<List<SeasonModel>> Function(String groupId) onFetch;

  _ControlledSeasonsRepository({
    this.cachedSeasons,
    required this.onFetch,
  });

  @override
  Future<List<SeasonModel>?> getCachedSeasons(String groupId) async =>
      cachedSeasons;

  @override
  Future<List<SeasonModel>> getSeasons(String groupId) => onFetch(groupId);

  @override
  Future<SeasonModel?> getCurrentSeason(String groupId) async => null;

  @override
  Future<SeasonModel> createSeason({
    required String groupId,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = true,
  }) =>
      throw UnimplementedError();

  @override
  Future<SeasonModel> updateSeason(SeasonModel season) =>
      throw UnimplementedError();

  @override
  Future<void> deleteSeason({
    required String groupId,
    required String seasonId,
  }) async {}
}

void _setupWithSeasons({
  SessionsRepository? sessions,
  PlayersRepository? players,
  MatchesRepository? matches,
  SeasonsRepository? seasons,
}) {
  AppServices.instance = AppServices(
    features: AppFeatures.personal(),
    groups: StubGroupsRepository(),
    members: StubMembershipRepository(),
    seasons: seasons ?? StubSeasonsRepository(),
    players: players ?? StubPlayersRepository(),
    playerAccounts: StubPlayerAccountRepository(),
    sessions: sessions ?? StubSessionsRepository(),
    matches: matches ?? StubMatchesRepository(),
    sessionArrivals: StubSessionArrivalsRepository(),
    actionLogs: StubActionLogsRepository(),
    auth: StubAuthService(),
    permissions: StubPermissionService(),
    outbox: StubMatchOutbox(),
    matchHistory: StubMatchHistoryStore(),
    customBadges: StubCustomBadgesRepository(),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupId = 'g-sh10';
  final cachedSession = SessionModel(
    id: 's-cache',
    groupId: groupId,
    title: 'Pelada Cacheada',
    sessionDate: DateTime(2026, 12, 20),
  );
  final freshSession = SessionModel(
    id: 's-fresh',
    groupId: groupId,
    title: 'Pelada Nova da Rede',
    sessionDate: DateTime(2026, 12, 28),
  );

  const cachedPlayers = [
    PlayerModel(id: 'p1', name: 'Zico Cache', rating: 9.0),
    PlayerModel(id: 'p2', name: 'Falcão Cache', rating: 8.5),
  ];
  const freshPlayers = [
    PlayerModel(id: 'p1', name: 'Zico Rede', rating: 9.2),
    PlayerModel(id: 'p2', name: 'Falcão Cache', rating: 8.5),
    PlayerModel(id: 'p3', name: 'Romário Novo', rating: 9.5),
  ];

  final cachedMatch = MatchModel(
    id: 'm-cache-1',
    sessionId: 's-cache',
    teamAScore: 2,
    teamBScore: 1,
    startTime: DateTime(2026, 12, 20, 19, 0),
    lineups: const [
      MatchLineupModel(matchId: 'm-cache-1', playerId: 'p1', team: 'red'),
      MatchLineupModel(matchId: 'm-cache-1', playerId: 'p2', team: 'white'),
    ],
    events: const [
      MatchEventModel(
        matchId: 'm-cache-1',
        playerId: 'p1',
        eventType: 'goal',
        team: 'red',
      ),
    ],
  );

  final freshMatch = MatchModel(
    id: 'm-fresh-2',
    sessionId: 's-fresh',
    teamAScore: 3,
    teamBScore: 0,
    startTime: DateTime(2026, 12, 28, 19, 0),
    lineups: const [
      MatchLineupModel(matchId: 'm-fresh-2', playerId: 'p3', team: 'red'),
      MatchLineupModel(matchId: 'm-fresh-2', playerId: 'p2', team: 'white'),
    ],
    events: const [
      MatchEventModel(
        matchId: 'm-fresh-2',
        playerId: 'p3',
        eventType: 'goal',
        team: 'red',
      ),
    ],
  );

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('SH10 — SessionsScreen', () {
    testWidgets('mostra cache na hora e atualiza quando rede responde',
        (tester) async {
      final completer = Completer<List<SessionModel>>();
      _setupWithSeasons(
        sessions: _ControlledSessionsRepository(
          cachedSessions: [cachedSession],
          onFetchGroup: (_) => completer.future,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: SessionsScreen(groupId: groupId)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Pelada Cacheada'), findsOneWidget);
      expect(find.text('Pelada Nova da Rede'), findsNothing);

      completer.complete([freshSession]);
      await tester.pumpAndSettle();

      expect(find.text('Pelada Nova da Rede'), findsOneWidget);
    });

    testWidgets('falha na rede não apaga a lista vinda do cache',
        (tester) async {
      _setupWithSeasons(
        sessions: _ControlledSessionsRepository(
          cachedSessions: [cachedSession],
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: SessionsScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pelada Cacheada'), findsOneWidget);
    });

    testWidgets('sem cache mostra loading enquanto aguarda a rede',
        (tester) async {
      final completer = Completer<List<SessionModel>>();
      _setupWithSeasons(
        sessions: _ControlledSessionsRepository(
          cachedSessions: null,
          onFetchGroup: (_) => completer.future,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: SessionsScreen(groupId: groupId)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete([freshSession]);
      await tester.pumpAndSettle();

      expect(find.text('Pelada Nova da Rede'), findsOneWidget);
    });
  });

  group('SH10 — PlayersScreen', () {
    testWidgets('mostra cache na hora e atualiza quando rede responde',
        (tester) async {
      final playersCompleter = Completer<List<PlayerModel>>();
      final matchesCompleter = Completer<List<MatchModel>>();
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) => playersCompleter.future,
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) => matchesCompleter.future,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: PlayersScreen(groupId: groupId)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      // Agrupamento A-Z: Falcão (F) está no topo; Zico (Z) pode ficar fora da dobra.
      expect(find.textContaining('FALC'), findsWidgets);
      expect(find.textContaining('ADRIANO'), findsNothing);

      playersCompleter.complete([
        const PlayerModel(id: 'p1', name: 'Zico Rede', rating: 9.2),
        const PlayerModel(id: 'p2', name: 'Falcão Cache', rating: 8.5),
        const PlayerModel(id: 'p3', name: 'Adriano Novo', rating: 9.5),
      ]);
      matchesCompleter.complete([cachedMatch, freshMatch]);
      await tester.pumpAndSettle();

      expect(find.textContaining('ADRIANO'), findsWidgets);
    });

    testWidgets('falha na rede não apaga jogadores do cache', (tester) async {
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: PlayersScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('FALC'), findsWidgets);
    });
  });

  group('SH10 — SeasonStatsScreen', () {
    testWidgets('mostra cache na hora e atualiza quando rede responde',
        (tester) async {
      final playersCompleter = Completer<List<PlayerModel>>();
      final matchesCompleter = Completer<List<MatchModel>>();
      final seasonsCompleter = Completer<List<SeasonModel>>();
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) => playersCompleter.future,
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) => matchesCompleter.future,
        ),
        seasons: _ControlledSeasonsRepository(
          cachedSeasons: const [],
          onFetch: (_) => seasonsCompleter.future,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: SeasonStatsScreen(groupId: groupId)),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Zico Cache'), findsWidgets);
      expect(find.text('Romário Novo'), findsNothing);

      playersCompleter.complete(freshPlayers);
      matchesCompleter.complete([cachedMatch, freshMatch]);
      seasonsCompleter.complete(const []);
      await tester.pumpAndSettle();

      expect(find.text('Romário Novo'), findsWidgets);
    });

    testWidgets('falha na rede não apaga estatísticas do cache',
        (tester) async {
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
        seasons: _ControlledSeasonsRepository(
          cachedSeasons: const [],
          onFetch: (_) async => throw Exception('Sem internet'),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(home: SeasonStatsScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Zico Cache'), findsWidgets);
    });
  });

  group('SH10 — PlayerDetailScreen', () {
    testWidgets('mostra cache na hora e atualiza quando rede responde',
        (tester) async {
      final playersCompleter = Completer<List<PlayerModel>>();
      final matchesCompleter = Completer<List<MatchModel>>();
      final seasonsCompleter = Completer<List<SeasonModel>>();
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) => playersCompleter.future,
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) => matchesCompleter.future,
        ),
        seasons: _ControlledSeasonsRepository(
          cachedSeasons: const [],
          onFetch: (_) => seasonsCompleter.future,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerDetailScreen(groupId: groupId, playerId: 'p1'),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('Zico Cache'), findsWidgets);

      playersCompleter.complete(freshPlayers);
      matchesCompleter.complete([cachedMatch, freshMatch]);
      seasonsCompleter.complete(const []);
      await tester.pumpAndSettle();

      expect(find.textContaining('Zico Rede'), findsWidgets);
    });

    testWidgets('falha na rede não apaga dados da carta vindos do cache',
        (tester) async {
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
        seasons: _ControlledSeasonsRepository(
          cachedSeasons: const [],
          onFetch: (_) async => throw Exception('Sem internet'),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerDetailScreen(groupId: groupId, playerId: 'p1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('Zico Cache'), findsWidgets);
    });
  });

  group('SH10 — PlayerComparisonScreen', () {
    testWidgets('mostra cache na hora e falha na rede não apaga comparação',
        (tester) async {
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) async => throw Exception('Sem internet'),
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerComparisonScreen(
            groupId: groupId,
            player1Id: 'p1',
            player2Id: 'p2',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('Zico Cache'), findsWidgets);
      expect(find.textContaining('Falcão Cache'), findsWidgets);
    });

    testWidgets('com cache e rede pendente abre na hora sem spinner',
        (tester) async {
      final playersCompleter = Completer<List<PlayerModel>>();
      final matchesCompleter = Completer<List<MatchModel>>();
      _setupWithSeasons(
        players: _ControlledPlayersRepository(
          cachedPlayers: cachedPlayers,
          onFetchGroup: (_) => playersCompleter.future,
        ),
        matches: _ControlledMatchesRepository(
          cachedMatches: [cachedMatch],
          onFetchGroup: (_) => matchesCompleter.future,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerComparisonScreen(
            groupId: groupId,
            player1Id: 'p1',
            player2Id: 'p2',
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.textContaining('Zico Cache'), findsWidgets);

      playersCompleter.complete(freshPlayers);
      matchesCompleter.complete([cachedMatch, freshMatch]);
      await tester.pumpAndSettle();

      expect(find.textContaining('Zico Rede'), findsWidgets);
    });
  });
}
