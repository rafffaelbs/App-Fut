import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:app_do_fut/widgets/history/history_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

HistoryMatch sample({bool gk = true}) => HistoryMatch(
      id: 'm1',
      number: 3,
      playedAt: DateTime(2026, 1, 1, 21, 14),
      durationLabel: '07:30',
      scoreRed: 3,
      scoreWhite: 2,
      red: [
        HistoryPlayer(id: 'a', name: 'Ana', isGoalkeeper: gk),
        const HistoryPlayer(id: 'b', name: 'Beto'),
      ],
      white: const [HistoryPlayer(id: 'c', name: 'Caio')],
      events: const [
        HistoryEvent(
            type: 'goal',
            team: 'red',
            playerId: 'b',
            playerName: 'Beto',
            assistId: 'a',
            assistName: 'Ana',
            minute: '02:10'),
        HistoryEvent(
            type: 'yellow_card',
            team: 'white',
            playerId: 'c',
            playerName: 'Caio',
            minute: '04:00'),
      ],
    );

Widget host(Widget w) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: w)),
    );

void main() {
  testWidgets('mostra número, horário, placar, goleiro e artilheiro', (tester) async {
    await tester.pumpWidget(host(HistoryMatchCard(match: sample())));
    expect(find.text('JOGO 3'), findsOneWidget);
    expect(find.text('21:14'), findsOneWidget);
    expect(find.text('07:30'), findsOneWidget);
    expect(find.text('3'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
    expect(find.text('🧤 Ana'), findsOneWidget);
    expect(find.text('sem goleiro registrado'), findsOneWidget); // time branco
    expect(find.text('⚽ Beto'), findsOneWidget);
  });

  testWidgets('toque abre escalações e linha do tempo', (tester) async {
    await tester.pumpWidget(host(HistoryMatchCard(match: sample())));
    expect(find.text('Assistência: Ana'), findsNothing);
    await tester.tap(find.text('JOGO 3'));
    await tester.pumpAndSettle();
    expect(find.text('Assistência: Ana'), findsOneWidget);
    expect(find.text('Cartão amarelo'), findsOneWidget);
    expect(find.text('ESCALAÇÕES'), findsOneWidget);
  });

  testWidgets('botão de editar só aparece para admin', (tester) async {
    await tester.pumpWidget(host(HistoryMatchCard(match: sample())));
    expect(find.byTooltip('Editar partida'), findsNothing);
    var edited = false;
    await tester.pumpWidget(host(HistoryMatchCard(
      match: sample(),
      showAdminActions: true,
      onEdit: () => edited = true,
    )));
    await tester.tap(find.byTooltip('Editar partida'));
    expect(edited, isTrue);
  });

  testWidgets('resumo da pelada', (tester) async {
    await tester.pumpWidget(host(const HistorySummaryCard(
      summary: HistorySummary(
        games: 4,
        goals: 11,
        redWins: 2,
        whiteWins: 1,
        draws: 1,
        topScorer: 'Ana',
        topScorerGoals: 5,
      ),
    )));
    expect(find.text('11'), findsOneWidget);
    expect(find.text('Ana (5)'), findsOneWidget);
    expect(find.text('Vit. Verm.'), findsOneWidget);
    expect(find.text('Vit. Br.'), findsOneWidget);
  });
}
