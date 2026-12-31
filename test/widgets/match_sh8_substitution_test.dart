import 'package:app_do_fut/screens/match/arrival_dialogs.dart';
import 'package:app_do_fut/services/substitution_store.dart';
import 'package:app_do_fut/utils/bench_time_calculator.dart';
import 'package:app_do_fut/utils/match_lineup_builder.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('SubstitutionStore salva e lê substituídos da partida atual e por partida',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();

    await SubstitutionStore.saveCurrent('sess1', const [
      SubbedOutEntry(
        player: {'id': 'p1', 'name': 'João'},
        team: 'red',
        isGoalkeeper: false,
      ),
    ]);

    final loadedCurrent = SubstitutionStore.readCurrent(prefs, 'sess1');
    expect(loadedCurrent.length, 1);
    expect(loadedCurrent.first.playerId, 'p1');
    expect(loadedCurrent.first.team, 'red');

    await SubstitutionStore.recordMatchSubbedOut('sess1', 'm1', {'p1'});
    final byMatch = SubstitutionStore.readByMatch(prefs, 'sess1');
    expect(byMatch['m1'], {'p1'});

    await SubstitutionStore.clearCurrent('sess1');
    expect(SubstitutionStore.readCurrent(prefs, 'sess1'), isEmpty);
  });

  test('buildMatchLineupMaps inclui substituído sem repetir e último time prevalece',
      () {
    final maps = buildMatchLineupMaps(
      redPlayers: const [
        {'id': 'p2', 'name': 'Pedro'},
        {'id': 'p3', 'name': 'Lucas'},
      ],
      whitePlayers: const [
        {'id': 'p1', 'name': 'João'}, // voltou a campo pelo outro time
      ],
      extraPlayers: const [
        (
          player: {'id': 'p1', 'name': 'João'},
          team: 'red',
          isGoalkeeper: false,
        ),
        (
          player: {'id': 'p9', 'name': 'Marcos'},
          team: 'white',
          isGoalkeeper: false,
        ),
      ],
    );

    expect(maps.length, 4);
    final p1Rows = maps.where((m) => m['player_id'] == 'p1').toList();
    expect(p1Rows.length, 1);
    expect(p1Rows.first['team'], 'white'); // último time vence

    final p9Rows = maps.where((m) => m['player_id'] == 'p9').toList();
    expect(p9Rows.length, 1);
    expect(p9Rows.first['team'], 'white');
  });

  test('SH8: substituído não conta na SH9 nem no tempo de banco', () {
    final m1 = FinishedMatchInfo(
      id: 'm1',
      endTime: DateTime(2026, 12, 30, 20, 0),
      playerIds: const {'p1', 'p2'},
    );
    final counts = FinishedMatchInfo.countOutfieldGames(
      [m1],
      excludedByMatch: const {
        'm1': {'p1'},
      },
    );
    expect(counts['p1'] ?? 0, 0);
    expect(counts['p2'], 1);

    final benchP1 = BenchTimeCalculator.calculate(
      playerId: 'p1',
      finishedMatches: [m1],
      excludedByMatch: const {
        'm1': {'p1'},
      },
    );
    expect(benchP1.hasPlayed, isFalse);
  });

  testWidgets('showSubstitutePlayerSheet lista fila e permite troca ou apenas tirar',
      (tester) async {
    Map<String, dynamic>? picked;
    bool removedOnly = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showSubstitutePlayerSheet(
                context: context,
                outgoing: const {'id': 'out', 'name': 'Carlos'},
                candidates: const [
                  {'id': 'in1', 'name': 'Rafael'},
                  {'id': 'in2', 'name': 'Bruno'},
                ],
                onSelectIncoming: (p) => picked = p,
                onRemoveOnly: () => removedOnly = true,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Substituir Carlos'), findsOneWidget);
    expect(find.text('Rafael'), findsOneWidget);
    expect(find.text('Bruno'), findsOneWidget);
    expect(find.text('Apenas tirar de campo'), findsOneWidget);

    await tester.tap(find.text('Rafael'));
    await tester.pumpAndSettle();
    expect(picked?['id'], 'in1');

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Apenas tirar de campo'));
    await tester.pumpAndSettle();
    expect(removedOnly, isTrue);
  });

  testWidgets('showSubstitutePlayerSheet com fila vazia só deixa tirar de campo',
      (tester) async {
    bool removedOnly = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showSubstitutePlayerSheet(
                context: context,
                outgoing: const {'id': 'out', 'name': 'Carlos'},
                candidates: const [],
                onSelectIncoming: (_) {},
                onRemoveOnly: () => removedOnly = true,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Nenhum jogador disponível na fila.'), findsOneWidget);
    await tester.tap(find.text('Apenas tirar de campo'));
    await tester.pumpAndSettle();
    expect(removedOnly, isTrue);
  });
}
