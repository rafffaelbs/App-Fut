import 'package:fl_chart/fl_chart.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/widgets/player/player_radar_chart.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('fica oculto quando games == 0', (tester) async {
    await tester.pumpWidget(_host(const PlayerRadarChart(
      playerStats: {'games': 0},
      advancedStats: {},
    )));

    expect(find.text('Perfil do Jogador'), findsNothing);
    expect(find.byType(RadarChart), findsNothing);
  });

  testWidgets('exibe gráfico radar e diálogo de ajuda quando games > 0',
      (tester) async {
    await tester.pumpWidget(_host(const PlayerRadarChart(
      playerStats: {
        'games': 4,
        'goals': 3,
        'assists': 2,
        'wins': 2,
        'draws': 1,
      },
      advancedStats: {
        'cleanSheets': 1,
        'totalTeamGoals': 10,
      },
    )));

    expect(find.text('Perfil do Jogador'), findsOneWidget);
    expect(find.byType(RadarChart), findsOneWidget);

    await tester.tap(find.byIcon(Icons.info_outline));
    await tester.pumpAndSettle();

    expect(find.text('Entenda o Gráfico'), findsOneWidget);
    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.text('Entenda o Gráfico'), findsNothing);
  });
}
