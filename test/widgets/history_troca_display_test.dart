import 'package:app_do_fut/services/troca_store.dart';
import 'package:app_do_fut/utils/history_match_view.dart';
import 'package:app_do_fut/utils/match_edit_state.dart';
import 'package:app_do_fut/widgets/history/history_widgets.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget w) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: w)),
    );

void main() {
  testWidgets(
      'HistoryMatchCard mostra A -> B na escalação e nos lances, mantendo gols/cartões dos dois',
      (tester) async {
    final match = HistoryMatch(
      id: 'm1',
      number: 1,
      playedAt: DateTime(2026, 12, 31, 20, 0),
      durationLabel: '08:00',
      scoreRed: 2,
      scoreWhite: 0,
      red: const [
        HistoryPlayer(id: 'g1', name: 'Goleiro1', isGoalkeeper: true),
        HistoryPlayer(id: 'a', name: 'Ana'),
        HistoryPlayer(id: 'b', name: 'Beto'),
      ],
      white: const [
        HistoryPlayer(id: 'c', name: 'Caio'),
      ],
      events: const [
        HistoryEvent(
          type: 'goal',
          team: 'red',
          playerId: 'a',
          playerName: 'Ana',
          minute: '01:00',
        ),
        HistoryEvent(
          type: 'goal',
          team: 'red',
          playerId: 'b',
          playerName: 'Beto',
          minute: '05:00',
        ),
        HistoryEvent(
          type: 'yellow_card',
          team: 'red',
          playerId: 'b',
          playerName: 'Beto',
          minute: '06:00',
        ),
      ],
    );

    const subs = [
      TrocaRecord(
        outId: 'a',
        outName: 'Ana',
        inId: 'b',
        inName: 'Beto',
        team: 'red',
        isGoalkeeper: false,
        minute: '03:00',
      ),
      TrocaRecord(
        outId: 'g1',
        outName: 'Goleiro1',
        inId: 'g2',
        inName: 'Goleiro2',
        team: 'red',
        isGoalkeeper: true,
        minute: '04:00',
      ),
    ];

    await tester.pumpWidget(
      _host(HistoryMatchCard(match: match, substitutions: subs)),
    );

    // Artilheiros mantêm os gols de Ana e Beto.
    expect(find.text('⚽ Ana'), findsOneWidget);
    expect(find.text('⚽ Beto'), findsOneWidget);

    // Expande o card.
    await tester.tap(find.text('JOGO 1'));
    await tester.pumpAndSettle();

    // Escalação: ícones de seta para Ana -> Beto e Goleiro1 -> Goleiro2 (mesmo Goleiro2 não estando na escalação gravada).
    expect(find.byIcon(Icons.arrow_forward), findsNWidgets(2));
    expect(find.textContaining('Ana', findRichText: true), findsWidgets);
    expect(find.textContaining('Goleiro2', findRichText: true), findsWidgets);

    // Lances: mostra trocas com minuto + eventos originais (gols e cartão).
    expect(find.text('Ana → Beto'), findsOneWidget);
    expect(find.text("03:00'"), findsOneWidget);
    expect(find.text('Goleiro1 → Goleiro2'), findsOneWidget);
    expect(find.text("04:00'"), findsOneWidget);
    expect(find.text('Cartão amarelo'), findsOneWidget);

    // Edição de partida não recebe trocas nos lances!
    final editState = MatchEditState.fromHistory(match);
    expect(editState.events.length, 3);
    expect(
      editState.events.every((e) => e.type == 'goal' || e.type == 'yellow_card'),
      isTrue,
    );
  });

  testWidgets('Partida sem trocas (antiga) renderiza sem setas de substituição',
      (tester) async {
    final match = HistoryMatch(
      id: 'm-old',
      number: 1,
      playedAt: DateTime(2026, 12, 31, 20, 0),
      durationLabel: '08:00',
      scoreRed: 0,
      scoreWhite: 0,
      red: const [
        HistoryPlayer(id: 'a', name: 'Ana'),
        HistoryPlayer(id: 'b', name: 'Beto'),
      ],
      white: const [HistoryPlayer(id: 'c', name: 'Caio')],
      events: const [],
    );

    await tester.pumpWidget(_host(HistoryMatchCard(match: match)));
    await tester.tap(find.text('JOGO 1'));
    await tester.pumpAndSettle();

    expect(find.byIcon(Icons.arrow_forward), findsNothing);
    expect(find.text('Ana'), findsOneWidget);
    expect(find.text('Beto'), findsOneWidget);
    expect(find.text('Nenhum lance registrado.'), findsOneWidget);
  });

  testWidgets('R3: HistoryMatchCard exibe A -> B -> A quando A volta no lugar de B',
      (tester) async {
    final match = HistoryMatch(
      id: 'm-return',
      number: 1,
      playedAt: DateTime(2026, 12, 31, 20, 0),
      durationLabel: '08:00',
      scoreRed: 0,
      scoreWhite: 0,
      red: const [
        HistoryPlayer(id: 'a', name: 'Ana'),
        HistoryPlayer(id: 'b', name: 'Beto'),
      ],
      white: const [HistoryPlayer(id: 'c', name: 'Caio')],
      events: const [],
    );

    const subs = [
      TrocaRecord(
        outId: 'a',
        outName: 'Ana',
        inId: 'b',
        inName: 'Beto',
        team: 'red',
        minute: '02:00',
      ),
      TrocaRecord(
        outId: 'b',
        outName: 'Beto',
        inId: 'a',
        inName: 'Ana',
        team: 'red',
        minute: '05:00',
      ),
    ];

    await tester.pumpWidget(
      _host(HistoryMatchCard(match: match, substitutions: subs)),
    );
    await tester.tap(find.text('JOGO 1'));
    await tester.pumpAndSettle();

    // Duas setas na linha da escalação: Ana -> Beto -> Ana.
    expect(find.byIcon(Icons.arrow_forward), findsNWidgets(2));
  });
}
