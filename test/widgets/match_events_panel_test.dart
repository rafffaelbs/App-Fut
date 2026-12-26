import 'package:app_do_fut/widgets/match/match_events_panel.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  Widget wrap(List<Map<String, dynamic>> events) {
    return MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 600,
          child: Stack(
            children: [
              Positioned.fill(child: MatchEventsPanel(events: events)),
            ],
          ),
        ),
      ),
    );
  }

  testWidgets('1 gol aparece uma única vez no painel de eventos (R5)',
      (tester) async {
    await tester.pumpWidget(wrap([
      {
        'type': 'goal',
        'playerId': 'p1',
        'player': 'Enzo',
        'team': 'Vermelho',
        'time': '01:23',
      },
    ]));
    await tester.pumpAndSettle();

    expect(find.text('Enzo'), findsOneWidget);
  });

  testWidgets('3 gols aparecem cada um exatamente uma vez (R5)',
      (tester) async {
    await tester.pumpWidget(wrap([
      {
        'type': 'goal',
        'playerId': 'p1',
        'player': 'Alice',
        'team': 'Vermelho',
        'time': '00:40',
      },
      {
        'type': 'goal',
        'playerId': 'p2',
        'player': 'Bruno',
        'team': 'Branco',
        'time': '01:10',
      },
      {
        'type': 'goal',
        'playerId': 'p3',
        'player': 'Caio',
        'team': 'Vermelho',
        'time': '02:05',
      },
    ]));
    await tester.pumpAndSettle();

    // Arrasta o cabeçalho do painel para cima para expandir a lista completa.
    await tester.drag(find.text('Caio'), const Offset(0, -350));
    await tester.pumpAndSettle();

    expect(find.text('Caio'), findsOneWidget);
    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
  });
}
