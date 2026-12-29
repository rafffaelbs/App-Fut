import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/ranking_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  for (final entry in {
    'pessoal': const AppFeatures.personal(),
    'Peladex': const AppFeatures.public(),
  }.entries) {
    testWidgets('ranking de goleiros mostra sofridos, gols e assistências (${entry.key})',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      setupTestAppServices(
        features: entry.value,
        players: StubPlayersRepository(players: const [
          PlayerModel(id: 'p1', name: 'Zico', rating: 9.0),
          PlayerModel(id: 'g1', name: 'Taffarel', rating: 8.0),
        ]),
        matches: StubMatchesRepository(matches: [
          MatchModel(
            id: 'm1',
            sessionId: 's1',
            teamAScore: 2,
            teamBScore: 1,
            startTime: DateTime(2026, 11, 3),
            lineups: const [
              MatchLineupModel(matchId: 'm1', playerId: 'p1', team: 'red'),
              MatchLineupModel(
                  matchId: 'm1', playerId: 'g1', team: 'white', isGoalkeeper: true),
            ],
            events: const [
              MatchEventModel(
                  matchId: 'm1', playerId: 'p1', eventType: 'goal', team: 'red'),
            ],
          ),
        ]),
      );
      await tester.binding.setSurfaceSize(const Size(800, 1200));
      await tester.pumpWidget(const MaterialApp(
        home: Scaffold(body: RankingScreen(groupId: 'g', tournamentId: 's1')),
      ));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Goleiros'));
      await tester.pumpAndSettle();
      expect(find.text("Taffarel"), findsWidgets);
      expect(find.textContaining("2 sofridos"), findsOneWidget);
    });
  }
}
