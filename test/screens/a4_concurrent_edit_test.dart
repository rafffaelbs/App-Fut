import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/screens/edit_match_screen.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _ConcurrentMatchesRepo extends StubMatchesRepository {
  List<MatchModel> serverMatches = const [];
  int updateCalls = 0;

  @override
  Future<List<MatchModel>> getMatchesBySessionFromServer(
    String sessionId,
  ) async =>
      serverMatches;

  @override
  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required events,
    lineups,
  }) async {
    updateCalls++;
    return MatchModel(
      id: matchId,
      sessionId: 's1',
      teamAScore: teamAScore,
      teamBScore: teamBScore,
    );
  }
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('A4: EditMatchScreen avisa quando outro admin alterou a partida no servidor', (tester) async {
    const original = HistoryMatch(
      id: 'm1',
      number: 1,
      playedAt: null,
      durationLabel: '7:00',
      scoreRed: 1,
      scoreWhite: 0,
      red: [HistoryPlayer(id: 'p1', name: 'Enzo')],
      white: [HistoryPlayer(id: 'p2', name: 'Carlos')],
      events: [
        HistoryEvent(
          type: 'goal',
          team: 'red',
          playerId: 'p1',
          playerName: 'Enzo',
        ),
      ],
    );
    final modifiedOnServer = MatchModel(
      id: 'm1',
      sessionId: 's1',
      teamAScore: 3,
      teamBScore: 2,
    );
    final repo = _ConcurrentMatchesRepo()..serverMatches = [modifiedOnServer];

    setupTestAppServices(
      features: const AppFeatures.personal(),
      matches: repo,
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: EditMatchScreen(
          tournamentId: 's1',
          groupId: 'g1',
          match: original,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Abre a aba de Lances e remove o lance para habilitar SALVAR.
    await tester.tap(find.textContaining('Lances'));
    await tester.pumpAndSettle();
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();

    await tester.tap(find.text('SALVAR'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.textContaining('Outra pessoa alterou esta partida enquanto você editava'),
      findsOneWidget,
    );
    expect(find.text('Ver a versão nova'), findsOneWidget);
    expect(find.text('Salvar por cima'), findsOneWidget);

    await tester.tap(find.text('Salvar por cima'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));
    expect(repo.updateCalls, 1);
  });
}
