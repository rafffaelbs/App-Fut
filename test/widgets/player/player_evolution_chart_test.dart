import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/utils/player_session_summary.dart';
import 'package:app_do_fut/widgets/player/player_evolution_chart.dart';
import 'package:app_do_fut/widgets/player/player_sessions_list.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

List<Map<String, dynamic>> _sampleData() => [
      {
        'label': '01/10',
        'Nota': 7.0,
        'Gols': 2,
        'Assistências': 1,
        'G+A': 3,
        'games': 2,
      },
      {
        'label': '08/10',
        'Nota': 8.0,
        'Gols': 1,
        'Assistências': 2,
        'G+A': 3,
        'games': 2,
      },
    ];

void main() {
  testWidgets('mostra mensagem vazia quando chartData está vazio',
      (tester) async {
    await tester.pumpWidget(_host(PlayerEvolutionChart(
      chartMetric: PlayerEvolutionChart.tabNota,
      chartPeriod: 'Sessão',
      chartAccumulated: false,
      chartData: const [],
      sessionSummaries: const [],
      sessionTitles: const {},
      onMetricChanged: (_) {},
      onPeriodChanged: (_) {},
      onAccumulatedChanged: (_) {},
    )));

    expect(find.text('Evolução'), findsOneWidget);
    expect(find.text('Jogue mais partidas para ver o gráfico.'), findsOneWidget);
  });

  testWidgets('troca de aba dispara onMetricChanged e exibe Peladas',
      (tester) async {
    String metric = PlayerEvolutionChart.tabNota;
    await tester.pumpWidget(_host(StatefulBuilder(
      builder: (context, setState) => PlayerEvolutionChart(
        chartMetric: metric,
        chartPeriod: 'Sessão',
        chartAccumulated: false,
        chartData: _sampleData(),
        sessionSummaries: [
          PlayerSessionSummary(
            sessionId: 's1',
            date: DateTime(2026, 10, 1),
            goals: 2,
            assists: 1,
            wins: 1,
            draws: 0,
            losses: 0,
          ),
        ],
        sessionTitles: const {'s1': 'Pelada Teste'},
        onMetricChanged: (m) => setState(() => metric = m),
        onPeriodChanged: (_) {},
        onAccumulatedChanged: (_) {},
      ),
    )));

    await tester.tap(find.text('Gols e Assist.'));
    await tester.pumpAndSettle();
    expect(metric, PlayerEvolutionChart.tabGoals);
    expect(find.text('G+A'), findsOneWidget);
    expect(find.text('Gols'), findsOneWidget);
    expect(find.text('Assistências'), findsOneWidget);

    await tester.tap(find.text('Peladas'));
    await tester.pumpAndSettle();
    expect(metric, PlayerEvolutionChart.tabSessions);
    expect(find.byType(PlayerSessionsList), findsOneWidget);
    expect(find.text('Pelada Teste'), findsOneWidget);
  });

  testWidgets('controles de período e acumulado chamam callbacks',
      (tester) async {
    String period = 'Sessão';
    bool accumulated = false;

    await tester.pumpWidget(_host(StatefulBuilder(
      builder: (context, setState) => PlayerEvolutionChart(
        chartMetric: PlayerEvolutionChart.tabNota,
        chartPeriod: period,
        chartAccumulated: accumulated,
        chartData: _sampleData(),
        sessionSummaries: const [],
        sessionTitles: const {},
        onMetricChanged: (_) {},
        onPeriodChanged: (v) => setState(() => period = v),
        onAccumulatedChanged: (v) => setState(() => accumulated = v),
      ),
    )));

    await tester.tap(find.text('Acumulado'));
    await tester.pumpAndSettle();
    expect(accumulated, isTrue);

    await tester.tap(find.text('Sessão'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mês').last);
    await tester.pumpAndSettle();
    expect(period, 'Mês');
  });
}
