import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/ranking_screen.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/shared/session_share_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'RankingScreen -> tocar compartilhar abre sheet com as 3 opções',
    (tester) async {
      final players = [
        const PlayerModel(id: 'p1', name: 'Ana'),
        const PlayerModel(id: 'p2', name: 'Beto'),
        const PlayerModel(id: 'p3', name: 'Caio'),
      ];
      final matches = [
        MatchModel(
          id: 'm1',
          sessionId: 's1',
          teamAScore: 2,
          teamBScore: 1,
          startTime: DateTime(2026, 12, 19),
          lineups: const [
            MatchLineupModel(matchId: 'm1', playerId: 'p1', team: 'red'),
            MatchLineupModel(matchId: 'm1', playerId: 'p2', team: 'white'),
            MatchLineupModel(matchId: 'm1', playerId: 'p3', team: 'red'),
          ],
          events: const [
            MatchEventModel(
              matchId: 'm1',
              playerId: 'p1',
              assistPlayerId: 'p3',
              eventType: 'goal',
              team: 'red',
            ),
          ],
        ),
      ];

      setupTestAppServices(
        players: StubPlayersRepository(players: players),
        matches: StubMatchesRepository(matches: matches),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: RankingScreen(
            groupId: 'g1',
            tournamentId: 's1',
            sessionTitle: 'Futsal Teste',
          ),
        ),
      );
      await tester.pumpAndSettle();

      final shareBtn = find.byTooltip('Compartilhar ranking');
      expect(shareBtn, findsOneWidget);

      await tester.tap(shareBtn);
      await tester.pumpAndSettle();

      expect(find.text('Texto para o WhatsApp'), findsOneWidget);
      expect(find.text('Imagem completa'), findsOneWidget);
      expect(find.text('Cartão para stories'), findsOneWidget);
    },
  );

  testWidgets(
    'SessionFullRankingShareImage renderiza todos os jogadores mesmo em lista grande',
    (tester) async {
      final tokens =
          AppThemeTokens.fromSelection(AppThemeSelection.personalDefault);
      final leaderboard = List.generate(
        18,
        (i) => {
          'name': 'Jogador ${i + 1}',
          'games': 4,
          'wins': 2,
          'draws': 1,
          'losses': 1,
          'goals': 18 - i,
          'assists': i % 4,
          'nota': 9.0 - (i * 0.1),
        },
      );

      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: SessionFullRankingShareImage(
              sessionName: 'Pelada Grande',
              sessionDate: DateTime(2026, 12, 19),
              matchCount: 6,
              leaderboard: leaderboard,
              tokens: tokens,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Pelada Grande'), findsOneWidget);
      expect(find.text('J'), findsOneWidget);
      expect(find.text('V'), findsOneWidget);
      expect(find.text('E'), findsOneWidget);
      expect(find.text('D'), findsOneWidget);
      expect(find.text('G'), findsOneWidget);
      expect(find.text('A'), findsOneWidget);
      expect(find.text('Nota'), findsOneWidget);

      // Todos os 18 jogadores devem estar presentes na árvore (sem corte).
      for (var i = 1; i <= 18; i++) {
        expect(find.text('Jogador $i'), findsOneWidget);
      }
    },
  );

  testWidgets(
    'SessionStoriesShareCard é vertical 9:16 e exibe pódio, artilheiro, assistências e partidas',
    (tester) async {
      final tokens =
          AppThemeTokens.fromSelection(AppThemeSelection.personalDefault);
      final leaderboard = [
        {'name': 'Ana', 'goals': 5, 'assists': 1, 'nota': 9.2},
        {'name': 'Beto', 'goals': 2, 'assists': 4, 'nota': 8.6},
        {'name': 'Caio', 'goals': 1, 'assists': 2, 'nota': 8.0},
        {'name': 'Dani', 'goals': 0, 'assists': 0, 'nota': 6.5},
      ];

      await tester.pumpWidget(
        MaterialApp(
          home: SingleChildScrollView(
            child: Center(
              child: SessionStoriesShareCard(
                sessionName: 'Pelada Noturna',
                sessionDate: DateTime(2026, 12, 19),
                matchCount: 7,
                leaderboard: leaderboard,
                tokens: tokens,
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final cardSize = tester.getSize(find.byType(SessionStoriesShareCard));
      expect(cardSize.width, 360);
      expect(cardSize.height, 640);
      expect((cardSize.width / cardSize.height), closeTo(9 / 16, 0.001));

      expect(find.text('PÓDIO'), findsOneWidget);
      expect(find.text('1º'), findsOneWidget);
      expect(find.text('2º'), findsOneWidget);
      expect(find.text('3º'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(find.text('Beto'), findsOneWidget);
      expect(find.text('Caio'), findsOneWidget);

      expect(find.text('Artilheiro'), findsOneWidget);
      expect(find.text('Ana (5)'), findsOneWidget);
      expect(find.text('Líder de assistências'), findsOneWidget);
      expect(find.text('Beto (4)'), findsOneWidget);
      expect(find.text('Partidas'), findsOneWidget);
      expect(find.text('7 partidas'), findsOneWidget);
    },
  );
}
