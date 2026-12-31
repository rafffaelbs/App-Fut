import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/edit_match_screen.dart';
import 'package:app_do_fut/screens/player_detail.dart';
import 'package:app_do_fut/screens/ranking_screen.dart';
import 'package:app_do_fut/screens/season_stats_screen.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:app_do_fut/widgets/player/player_overall_section.dart';
import 'package:app_do_fut/widgets/shared/ranking_player_bits.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../helpers/test_app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Onda 3 @w2 — UI e tokens', () {
    testWidgets('COM-05: PlayerOverallSection usa cantos 0 no Várzea sem alterar cor da nota',
        (tester) async {
      const customColor = Color(0xFFE040FB);
      final varzeaTheme = AppTheme.build(
        const AppThemeSelection(
          style: AppStyle.varzea,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: varzeaTheme,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PlayerOverallSection(
                nota: 9.4,
                overall: 88,
                playerStats: const {'games': 5, 'wins': 4},
                advancedStats: const {},
                community: const CommunityAttributes(),
                ratingColorBuilder: (_) => customColor,
                onShowRatingBreakdown: () {},
              ),
            ),
          ),
        ),
      );

      final pillFinder = find.ancestor(
        of: find.text('9.4 / 10'),
        matching: find.byType(Container),
      );
      final container = tester.widget<Container>(pillFinder.first);
      final deco = container.decoration! as BoxDecoration;
      expect(deco.borderRadius, BorderRadius.circular(0));
      expect(deco.color, customColor);
    });

    testWidgets('ES-03: EditMatchScreen aplica formatTitle no AppBar no estilo Estádio',
        (tester) async {
      setupTestAppServices();
      final estadioTheme = AppTheme.build(
        const AppThemeSelection(
          style: AppStyle.estadio,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: estadioTheme,
          home: const EditMatchScreen(
            tournamentId: 's1',
            groupId: 'g1',
            match: HistoryMatch(
              id: 'm1',
              number: 2,
              playedAt: null,
              durationLabel: '07:00',
              scoreRed: 1,
              scoreWhite: 0,
              red: [HistoryPlayer(id: 'a', name: 'Ana')],
              white: [HistoryPlayer(id: 'b', name: 'Beto')],
              events: [],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('EDITAR JOGO 2'), findsOneWidget);
    });

    testWidgets('T2-10: PlayerDetailScreen deixa Comparar visível e agrupa edição em Editar perfil',
        (tester) async {
      final players = [
        const PlayerModel(id: 'p1', name: 'Gabriel Silva'),
        const PlayerModel(id: 'p2', name: 'Lucas Mendes'),
      ];
      setupTestAppServices(
        features: const AppFeatures.personal(),
        players: StubPlayersRepository(players: players),
        permissions: StubPermissionService(adminResult: true),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Gabriel Silva',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Comparar'), findsOneWidget);
      expect(find.text('Editar perfil'), findsOneWidget);
      // Botões individuais não ficam mais empilhados fora do sheet
      expect(find.text('Mudar foto'), findsNothing);
      expect(find.text('Editar nome'), findsNothing);
      expect(find.text('Atributos'), findsNothing);

      await tester.tap(find.text('Editar perfil'));
      await tester.pumpAndSettle();

      expect(find.text('Mudar foto'), findsOneWidget);
      expect(find.text('Editar nome'), findsOneWidget);
      expect(find.text('Atributos'), findsOneWidget);
      expect(find.text('Som de Gol'), findsOneWidget);
    });

    testWidgets('T2-10 (readonly): PlayerDetailScreen oculta Editar perfil em webReadonly',
        (tester) async {
      final players = [
        const PlayerModel(id: 'p1', name: 'Gabriel Silva'),
      ];
      setupTestAppServices(
        features: const AppFeatures.webReadonly(),
        players: StubPlayersRepository(players: players),
        permissions: StubPermissionService(adminResult: false),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: PlayerDetailScreen(
            groupId: 'g1',
            playerId: 'p1',
            initialPlayerName: 'Gabriel Silva',
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Comparar'), findsOneWidget);
      expect(find.text('Editar perfil'), findsNothing);
    });

    testWidgets('T2-07 & COM-04: RankingScreen exibe Melhor Time sem ícone e usa RatingPill.podium',
        (tester) async {
      final players = [
        const PlayerModel(id: 'p1', name: 'Ana'),
        const PlayerModel(id: 'p2', name: 'Beto'),
        const PlayerModel(id: 'p3', name: 'Caio'),
      ];
      final match = MatchModel(
        id: 'm1',
        sessionId: 's1',
        teamAScore: 2,
        teamBScore: 1,
        lineups: const [
          MatchLineupModel(matchId: 'm1', playerId: 'p1', team: 'red'),
          MatchLineupModel(matchId: 'm1', playerId: 'p2', team: 'red'),
          MatchLineupModel(matchId: 'm1', playerId: 'p3', team: 'white'),
        ],
        events: const [],
      );
      setupTestAppServices(
        players: StubPlayersRepository(players: players),
        matches: StubMatchesRepository(matches: [match]),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: RankingScreen(tournamentId: 's1', groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Melhor Time'), findsOneWidget);
      expect(find.byIcon(Icons.emoji_events), findsNothing);
      final pills = tester.widgetList<RatingPill>(find.byType(RatingPill)).toList();
      expect(pills, isNotEmpty);
      expect(pills.first.minWidth, 54);
    });

    testWidgets('T2-01 & T2-04: SeasonStatsScreen usa título curto Geral e RatingPill.podium',
        (tester) async {
      final players = [
        const PlayerModel(id: 'p1', name: 'Ana'),
        const PlayerModel(id: 'p2', name: 'Beto'),
        const PlayerModel(id: 'p3', name: 'Caio'),
      ];
      final match = MatchModel(
        id: 'm1',
        sessionId: 's1',
        teamAScore: 2,
        teamBScore: 1,
        lineups: const [
          MatchLineupModel(matchId: 'm1', playerId: 'p1', team: 'red'),
          MatchLineupModel(matchId: 'm1', playerId: 'p2', team: 'red'),
          MatchLineupModel(matchId: 'm1', playerId: 'p3', team: 'white'),
        ],
        events: const [],
      );
      setupTestAppServices(
        players: StubPlayersRepository(players: players),
        matches: StubMatchesRepository(matches: [match]),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: SeasonStatsScreen(groupId: 'g1'),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Geral'), findsOneWidget);
      expect(find.text('Classificação Geral'), findsNothing);
      final pills = tester.widgetList<RatingPill>(find.byType(RatingPill)).toList();
      expect(pills, isNotEmpty);
      expect(pills.first.minWidth, 54);
    });
  });
}
