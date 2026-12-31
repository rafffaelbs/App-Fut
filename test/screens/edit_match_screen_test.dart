import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/edit_match_screen.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import '../helpers/test_app_services.dart';

class _CapturingMatches extends StubMatchesRepository {
  int? red, white;
  List<MatchEventModel>? events;
  List<MatchLineupModel>? lineups;
  bool called = false;

  @override
  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,
    List<MatchLineupModel>? lineups,
  }) async {
    called = true;
    red = teamAScore;
    white = teamBScore;
    this.events = events;
    this.lineups = lineups;
    return MatchModel(id: matchId, sessionId: 's');
  }
}

PlayerModel pl(String id, String name) =>
    PlayerModel.fromMap({'id': id, 'name': name});

HistoryMatch sample() => const HistoryMatch(
      id: 'm1',
      number: 2,
      playedAt: null,
      durationLabel: '07:00',
      scoreRed: 1,
      scoreWhite: 0,
      red: [
        HistoryPlayer(id: 'a', name: 'Ana', isGoalkeeper: true),
        HistoryPlayer(id: 'b', name: 'Beto'),
      ],
      white: [HistoryPlayer(id: 'c', name: 'Caio')],
      events: [
        HistoryEvent(
            type: 'goal',
            team: 'red',
            playerId: 'b',
            playerName: 'Beto',
            minute: '02:00'),
      ],
    );

void main() {
  late _CapturingMatches matches;

  Future<void> open(WidgetTester tester) async {
    matches = _CapturingMatches();
    setupTestAppServices(
      matches: matches,
      players: StubPlayersRepository(players: [
        pl('a', 'Ana'),
        pl('b', 'Beto'),
        pl('c', 'Caio'),
        pl('z', 'Zeca'),
      ]),
    );
    await tester.pumpWidget(MaterialApp(
      home: EditMatchScreen(
        tournamentId: 's',
        groupId: 'g',
        match: sample(),
      ),
    ));
    await tester.pumpAndSettle();
  }

  testWidgets('SALVAR começa desabilitado; sem mudanças não grava nada', (tester) async {
    await open(tester);
    expect(find.text('Editar Jogo 2'), findsOneWidget);
    final save = tester.widget<TextButton>(find.widgetWithText(TextButton, 'SALVAR'));
    expect(save.onPressed, isNull);
    expect(matches.called, isFalse);
  });

  testWidgets('trocar jogador com lances: "Trocar tudo" grava escalação e lances do novo', (tester) async {
    await open(tester);
    // menu do Beto -> Trocar por outro jogador
    final betoTile = find.ancestor(of: find.text('Beto'), matching: find.byType(ListTile));
    await tester.tap(find.descendant(of: betoTile, matching: find.byType(PopupMenuButton<String>)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trocar por outro jogador'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Zeca'));
    await tester.pumpAndSettle();
    expect(find.text('Trocar tudo'), findsOneWidget);
    await tester.tap(find.text('Trocar tudo'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();

    expect(matches.called, isTrue);
    expect(matches.red, 1);
    expect(matches.white, 0);
    expect(matches.lineups!.map((l) => l.playerId).toSet(), {'a', 'z', 'c'});
    expect(matches.lineups!.firstWhere((l) => l.playerId == 'a').isGoalkeeper, isTrue);
    expect(matches.events!.single.playerId, 'z');
    expect(matches.events!.single.team, 'red');
  });

  testWidgets('apagar só um lance recalcula o placar e não mexe na escalação', (tester) async {
    await open(tester);
    await tester.tap(find.text('Lances (1)'));
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('Apagar lance'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('SALVAR'));
    await tester.pumpAndSettle();
    expect(matches.called, isTrue);
    expect(matches.red, 0);
    expect(matches.events, isEmpty);
    expect(matches.lineups, isNull); // escalação intacta
  });

  testWidgets('T3-06: placar manual divergente destaca aviso com ícone de atenção', (tester) async {
    await open(tester);
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);

    await tester.tap(find.byType(Switch));
    await tester.pumpAndSettle();
    // Ainda igual aos lances (1 x 0)
    expect(find.byIcon(Icons.warning_amber_rounded), findsNothing);

    // Incrementa o placar do time vermelho para divergir dos lances
    await tester.tap(find.byIcon(Icons.add_circle_outline).first);
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.warning_amber_rounded), findsOneWidget);
    expect(find.text('Placar manual · os lances somam 1 x 0'), findsOneWidget);
  });
}
