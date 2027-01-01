import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/matches_repository.dart';
import 'package:app_do_fut/domain/repositories/players_repository.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_badge_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/history_screen.dart';
import 'package:app_do_fut/screens/ranking_screen.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import '../helpers/test_app_services.dart';

class _ControlledMatchesRepository implements MatchesRepository {
  final List<MatchModel>? cachedMatches;
  final Future<List<MatchModel>> Function(String sessionId) onFetchSession;
  bool _lastLoadFromCache;

  _ControlledMatchesRepository({
    this.cachedMatches,
    required this.onFetchSession,
    bool lastLoadFromCache = false,
  }) : _lastLoadFromCache = lastLoadFromCache;

  set lastLoadFromCache(bool v) => _lastLoadFromCache = v;

  @override
  bool get lastLoadFromCache => _lastLoadFromCache;

  @override
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId) async =>
      cachedMatches;

  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async =>
      null;

  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(String sessionId) =>
      getMatchesBySession(sessionId);

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) =>
      onFetchSession(sessionId);

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async => const [];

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
  }) async =>
      throw UnimplementedError();

  @override
  Future<void> deleteMatch(String matchId) async {}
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
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) =>
      throw UnimplementedError();

  @override
  Future<PlayerModel?> getPlayerById(String playerId) async => null;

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

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupId = 'g-cache-first';
  const sessionId = 's-cache-first';

  const cachedPlayers = [
    PlayerModel(id: 'p1', name: 'Zico Cache', rating: 9.0),
    PlayerModel(id: 'p2', name: 'Falcão Cache', rating: 8.5),
  ];

  const freshPlayers = [
    PlayerModel(id: 'p1', name: 'Zico Cache', rating: 9.0),
    PlayerModel(id: 'p2', name: 'Falcão Cache', rating: 8.5),
    PlayerModel(id: 'p3', name: 'Romário Novo', rating: 9.5),
  ];

  final cachedMatch = MatchModel(
    id: 'm-cache-1',
    sessionId: sessionId,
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
    sessionId: sessionId,
    teamAScore: 3,
    teamBScore: 0,
    startTime: DateTime(2026, 12, 20, 19, 15),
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

  group('SH10 — RankingScreen cache-first', () {
    testWidgets(
      'mostra o cache na hora antes da resposta da rede e atualiza quando a rede chega',
      (tester) async {
        final playersCompleter = Completer<List<PlayerModel>>();
        final matchesCompleter = Completer<List<MatchModel>>();

        setupTestAppServices(
          players: _ControlledPlayersRepository(
            cachedPlayers: cachedPlayers,
            onFetchGroup: (_) => playersCompleter.future,
          ),
          matches: _ControlledMatchesRepository(
            cachedMatches: [cachedMatch],
            onFetchSession: (_) => matchesCompleter.future,
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: RankingScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        // Apenas microtasks + frame: rede ainda pendente nos Completers.
        await tester.pump();
        await tester.pump();

        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('Zico Cache'), findsWidgets);
        expect(find.text('Romário Novo'), findsNothing);

        // Rede responde com dados novos.
        playersCompleter.complete(freshPlayers);
        matchesCompleter.complete([cachedMatch, freshMatch]);
        await tester.pumpAndSettle();

        expect(find.text('Romário Novo'), findsWidgets);
        expect(
          find.text('Sem conexão. Mostrando dados salvos.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'falha de rede mantém a lista do cache visível e mostra aviso discreto',
      (tester) async {
        final matchesCompleter = Completer<List<MatchModel>>();

        setupTestAppServices(
          players: _ControlledPlayersRepository(
            cachedPlayers: cachedPlayers,
            onFetchGroup: (_) async => throw Exception('SocketException'),
          ),
          matches: _ControlledMatchesRepository(
            cachedMatches: [cachedMatch],
            onFetchSession: (_) => matchesCompleter.future,
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: RankingScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        await tester.pump();
        await tester.pump();

        // Cache já está na tela antes da falha.
        expect(find.text('Zico Cache'), findsWidgets);

        // Rede falha.
        matchesCompleter.completeError(Exception('SocketException: offline'));
        await tester.pumpAndSettle();

        // Lista do cache continua visível (nunca apagada) + aviso discreto.
        expect(find.text('Zico Cache'), findsWidgets);
        expect(
          find.text('Sem conexão. Mostrando dados salvos.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'sem cache e sem rede mostra mensagem clara de erro com Tentar novamente',
      (tester) async {
        setupTestAppServices(
          players: _ControlledPlayersRepository(
            cachedPlayers: null,
            onFetchGroup: (_) async => throw Exception('SocketException'),
          ),
          matches: _ControlledMatchesRepository(
            cachedMatches: null,
            onFetchSession: (_) async => throw Exception('SocketException'),
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: RankingScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            'Não foi possível carregar o ranking. Verifique sua conexão.',
          ),
          findsOneWidget,
        );
        expect(find.text('Tentar novamente'), findsOneWidget);
      },
    );

    testWidgets(
      'funciona normalmente no modo somente leitura (web_readonly)',
      (tester) async {
        setupTestAppServices(
          features: const AppFeatures.webReadonly(),
          players: StubPlayersRepository(players: cachedPlayers),
          matches: StubMatchesRepository(matches: [cachedMatch]),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: RankingScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        await tester.pumpAndSettle();

        expect(find.text('Zico Cache'), findsWidgets);
        expect(
          find.text('Sem conexão. Mostrando dados salvos.'),
          findsNothing,
        );
      },
    );
  });

  group('SH10 — HistoryScreen cache-first', () {
    testWidgets(
      'mostra o cache na hora antes da resposta da rede e atualiza quando a rede chega',
      (tester) async {
        final playersCompleter = Completer<List<PlayerModel>>();
        final matchesCompleter = Completer<List<MatchModel>>();

        setupTestAppServices(
          players: _ControlledPlayersRepository(
            cachedPlayers: cachedPlayers,
            onFetchGroup: (_) => playersCompleter.future,
          ),
          matches: _ControlledMatchesRepository(
            cachedMatches: [cachedMatch],
            onFetchSession: (_) => matchesCompleter.future,
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HistoryScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        await tester.pump();
        await tester.pump();

        // Já mostra JOGO 1 do cache enquanto a rede está pendente.
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.text('JOGO 1'), findsOneWidget);
        expect(find.text('JOGO 2'), findsNothing);

        // Rede responde com 2 partidas.
        playersCompleter.complete(freshPlayers);
        matchesCompleter.complete([cachedMatch, freshMatch]);
        await tester.pumpAndSettle();

        expect(find.text('JOGO 1'), findsOneWidget);
        expect(find.text('JOGO 2'), findsOneWidget);
        expect(
          find.text('Sem conexão. Mostrando dados salvos.'),
          findsNothing,
        );
      },
    );

    testWidgets(
      'falha de rede mantém a lista do cache visível e mostra aviso discreto',
      (tester) async {
        final matchesCompleter = Completer<List<MatchModel>>();

        setupTestAppServices(
          players: _ControlledPlayersRepository(
            cachedPlayers: cachedPlayers,
            onFetchGroup: (_) async => throw Exception('SocketException'),
          ),
          matches: _ControlledMatchesRepository(
            cachedMatches: [cachedMatch],
            onFetchSession: (_) => matchesCompleter.future,
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HistoryScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        await tester.pump();
        await tester.pump();

        expect(find.text('JOGO 1'), findsOneWidget);

        // Rede falha.
        matchesCompleter.completeError(Exception('SocketException: offline'));
        await tester.pumpAndSettle();

        // Lista continua visível + aviso discreto (nunca substitui pela tela de erro).
        expect(find.text('JOGO 1'), findsOneWidget);
        expect(
          find.text('Sem conexão. Mostrando dados salvos.'),
          findsOneWidget,
        );
        expect(
          find.text(
            'Não foi possível carregar o histórico. Verifique sua conexão.',
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'sem cache e sem rede mostra mensagem clara de erro com Tentar novamente',
      (tester) async {
        setupTestAppServices(
          players: _ControlledPlayersRepository(
            cachedPlayers: null,
            onFetchGroup: (_) async => throw Exception('SocketException'),
          ),
          matches: _ControlledMatchesRepository(
            cachedMatches: null,
            onFetchSession: (_) async => throw Exception('SocketException'),
          ),
        );

        await tester.pumpWidget(
          const MaterialApp(
            home: HistoryScreen(groupId: groupId, tournamentId: sessionId),
          ),
        );

        await tester.pumpAndSettle();

        expect(
          find.text(
            'Não foi possível carregar o histórico. Verifique sua conexão.',
          ),
          findsOneWidget,
        );
        expect(find.text('Tentar novamente'), findsOneWidget);
      },
    );
  });
}
