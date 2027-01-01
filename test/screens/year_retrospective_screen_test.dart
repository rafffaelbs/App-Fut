import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/season_stats_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _RetroMatchesRepository extends StubMatchesRepository {
  final List<MatchModel> _matches;
  _RetroMatchesRepository(this._matches);

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async => _matches;

  @override
  Future<List<MatchModel>> getCachedMatchesByGroup(String groupId) async =>
      _matches;
}

class _RetroSessionsRepository extends StubSessionsRepository {
  final List<SessionModel> _sessions;
  _RetroSessionsRepository(this._sessions);

  @override
  Future<List<SessionModel>> getSessionsByGroup(String groupId) async =>
      _sessions;

  @override
  Future<List<SessionModel>> getCachedSessionsByGroup(String groupId) async =>
      _sessions;
}

void main() {
  final ana = PlayerModel(id: 'p1', name: 'Ana');
  final beto = PlayerModel(id: 'p2', name: 'Beto');
  final caio = PlayerModel(id: 'p3', name: 'Caio');
  final players = [ana, beto, caio];

  final sessions = [
    SessionModel(
      id: 's26',
      groupId: 'g1',
      title: 'Pelada de 2026',
      sessionDate: DateTime(2026, 6, 15),
    ),
    SessionModel(
      id: 's27',
      groupId: 'g1',
      title: 'Pelada de 2027',
      sessionDate: DateTime(2027, 1, 2),
    ),
  ];

  final matches = [
    MatchModel(
      id: 'm26',
      sessionId: 's26',
      startTime: DateTime(2026, 6, 15, 20, 0),
      teamAScore: 3,
      teamBScore: 1,
      lineups: [
        MatchLineupModel(matchId: 'm26', playerId: 'p1', team: 'red', player: ana),
        MatchLineupModel(matchId: 'm26', playerId: 'p2', team: 'red', player: beto),
        MatchLineupModel(matchId: 'm26', playerId: 'p3', team: 'white', player: caio),
      ],
      events: const [
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p1',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p2',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm26',
          playerId: 'p3',
          eventType: 'goal',
          team: 'white',
        ),
      ],
    ),
    MatchModel(
      id: 'm27',
      sessionId: 's27',
      startTime: DateTime(2027, 1, 2, 20, 0),
      teamAScore: 2,
      teamBScore: 0,
      lineups: [
        MatchLineupModel(matchId: 'm27', playerId: 'p3', team: 'red', player: caio),
        MatchLineupModel(matchId: 'm27', playerId: 'p1', team: 'white', player: ana),
      ],
      events: const [
        MatchEventModel(
          matchId: 'm27',
          playerId: 'p3',
          eventType: 'goal',
          team: 'red',
        ),
        MatchEventModel(
          matchId: 'm27',
          playerId: 'p3',
          eventType: 'goal',
          team: 'red',
        ),
      ],
    ),
  ];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setupTestAppServices(
      features: const AppFeatures.personal(),
      players: StubPlayersRepository(players: players),
      matches: _RetroMatchesRepository(matches),
      sessions: _RetroSessionsRepository(sessions),
    );
  });

  testWidgets(
    'SeasonStatsScreen -> abre Retrospectiva -> escolhe ano 2026 -> passa stories -> ve Compartilhar',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const SeasonStatsScreen(groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();

      // Abre a Retrospectiva pelo botão da tela de estatísticas
      final openBtn = find.byKey(const Key('open_retrospective_button'));
      expect(openBtn, findsOneWidget);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      expect(find.text('Retrospectiva 2027'), findsOneWidget);
      expect(find.text('Compartilhar'), findsOneWidget);

      // Seleciona o ano 2026 no dropdown
      await tester.tap(find.byKey(const Key('retro_year_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026').last);
      await tester.pumpAndSettle();

      expect(find.text('Retrospectiva 2026'), findsOneWidget);
      expect(find.text('Temporada 2026'), findsOneWidget);

      // Passa para o próximo story com o dedo
      await tester.drag(
        find.byKey(const Key('retro_story_pageview')),
        const Offset(-600, 0),
      );
      await tester.pumpAndSettle();

      expect(find.text('Os Donos do Ano'), findsOneWidget);
      expect(find.textContaining('Ana'), findsWidgets);
    },
  );

  testWidgets(
    'PlayerDetailScreen -> abre Retrospectiva focada no jogador',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData.dark(),
          home: const PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Ana',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final openBtn =
          find.byKey(const Key('open_player_retrospective_button'));
      expect(openBtn, findsOneWidget);
      await tester.ensureVisible(openBtn);
      await tester.tap(openBtn);
      await tester.pumpAndSettle();

      // Abre na visão do jogador (com nome Ana e botão Compartilhar)
      expect(find.text('Compartilhar'), findsOneWidget);
      expect(find.byKey(const Key('retro_player_dropdown')), findsOneWidget);

      // Alterna para 2026 e verifica o card da Ana
      await tester.tap(find.byKey(const Key('retro_year_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('2026').last);
      await tester.pumpAndSettle();

      expect(find.text('Ana'), findsWidgets);
      expect(find.text('SEU ANO EM 2026'), findsOneWidget);
    },
  );
}
