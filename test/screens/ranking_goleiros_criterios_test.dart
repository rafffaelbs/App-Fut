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

MatchModel _m(String id, int a, int b, String gkRed, String gkWhite) => MatchModel(
      id: id,
      sessionId: 's1',
      teamAScore: a,
      teamBScore: b,
      startTime: DateTime(2026, 11, 3),
      lineups: [
        MatchLineupModel(matchId: id, playerId: gkRed, team: 'red', isGoalkeeper: true),
        MatchLineupModel(matchId: id, playerId: gkWhite, team: 'white', isGoalkeeper: true),
      ],
      events: const [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // G1 (vermelho): sofre 0 e 0 -> 2 jogos, 0 sofridos, 2 CS.
  // G2 (branco): sofre 2 e 3 -> 2 jogos, 5 sofridos... G3 só 1 jogo, 1 sofrido.
  final matches = [
    _m('m1', 2, 0, 'g1', 'g2'), // g1 sofre 0, g2 sofre 2
    _m('m2', 3, 0, 'g1', 'g3'), // g1 sofre 0, g3 sofre 3
    _m('m3', 1, 1, 'g3', 'g2'), // g3 sofre 1, g2 sofre 1
  ];

  const crit = {
    // critério: (rótulo em destaque, primeiro do pódio)
    'Clean Sheets': ('Jogos sem sofrer gol', null),
    'Gols Sofridos': ('Gols sofridos', 'G1'),
    'Jogos': ('Jogos', null),
  };

  for (final f in {
    'pessoal': const AppFeatures.personal(),
    'Peladex': const AppFeatures.public(),
  }.entries) {
    for (final c in crit.entries) {
      testWidgets('goleiros ordenados por ${c.key} (${f.key})', (tester) async {
        SharedPreferences.setMockInitialValues({});
        setupTestAppServices(
          features: f.value,
          players: StubPlayersRepository(players: const [
            PlayerModel(id: 'g1', name: 'G1', rating: 8),
            PlayerModel(id: 'g2', name: 'G2', rating: 8),
            PlayerModel(id: 'g3', name: 'G3', rating: 8),
          ]),
          matches: StubMatchesRepository(matches: matches),
        );
        await tester.binding.setSurfaceSize(const Size(800, 1400));
        await tester.pumpWidget(const MaterialApp(
          home: Scaffold(body: RankingScreen(groupId: 'g', tournamentId: 's1')),
        ));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Goleiros'));
        await tester.pumpAndSettle();

        await tester.tap(find.byType(DropdownButton<String>));
        await tester.pumpAndSettle();
        await tester.tap(find.text(c.key).last);
        await tester.pumpAndSettle();

        // O rótulo em destaque do pódio acompanha o critério escolhido.
        expect(find.text(c.value.$1), findsWidgets);
        if (c.key != 'Clean Sheets') {
          expect(find.text('Jogos sem sofrer gol'), findsNothing);
        }
        if (c.value.$2 != null) {
          // G1 não sofreu gol: lidera em CS e em menos gols sofridos.
          final g1 = tester.getTopLeft(find.text('G1').first);
          final g2 = tester.getTopLeft(find.text('G2').first);
          final g3 = tester.getTopLeft(find.text('G3').first);
          // Pódio: 2º à esquerda, 1º no meio, 3º à direita.
          expect(g1.dx > g2.dx && g1.dx < g3.dx, isTrue,
              reason: 'G1 deve ser o 1º (meio), G2 o 2º e G3 o 3º');
        }
      });
    }
  }

  testWidgets('singular: "1 jogo"', (tester) async {
    SharedPreferences.setMockInitialValues({});
    setupTestAppServices(
      features: const AppFeatures.public(),
      players: StubPlayersRepository(players: const [
        PlayerModel(id: 'g1', name: 'G1', rating: 8),
        PlayerModel(id: 'g2', name: 'G2', rating: 8),
      ]),
      matches: StubMatchesRepository(matches: [_m('m1', 1, 0, 'g1', 'g2')]),
    );
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: RankingScreen(groupId: 'g', tournamentId: 's1')),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goleiros'));
    await tester.pumpAndSettle();
    expect(find.text('1 jogo'), findsWidgets);
    expect(find.text('1 jogos'), findsNothing);
  });

  testWidgets('Ver todos: colunas de gols e assistências e ordem por gols sofridos',
      (tester) async {
    SharedPreferences.setMockInitialValues({});
    setupTestAppServices(
      features: const AppFeatures.public(),
      players: StubPlayersRepository(players: const [
        PlayerModel(id: 'g1', name: 'G1', rating: 8),
        PlayerModel(id: 'g2', name: 'G2', rating: 8),
        PlayerModel(id: 'g3', name: 'G3', rating: 8),
        PlayerModel(id: 'g4', name: 'G4', rating: 8),
      ]),
      matches: StubMatchesRepository(matches: [
        _m('m1', 3, 0, 'g4', 'g1'), // g4 sofre 0, g1 sofre 3
        _m('m2', 2, 1, 'g2', 'g3'), // g2 sofre 1, g3 sofre 2
      ]),
    );
    await tester.binding.setSurfaceSize(const Size(800, 1400));
    await tester.pumpWidget(const MaterialApp(
      home: Scaffold(body: RankingScreen(groupId: 'g', tournamentId: 's1')),
    ));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Goleiros'));
    await tester.pumpAndSettle();
    await tester.tap(find.textContaining('Ver todos'));
    await tester.pumpAndSettle();
    expect(find.text('Ranking Completo (Goleiros)'), findsOneWidget);
    expect(find.text('G'), findsWidgets);
    expect(find.text('A'), findsWidgets);
    await tester.tap(find.text('GS'));
    await tester.pumpAndSettle();
    final ys = {
      for (final n in ['G4', 'G2', 'G3', 'G1'])
        n: tester.getTopLeft(find.text(n).last).dy,
    };
    expect(ys['G4']! < ys['G2']! && ys['G2']! < ys['G3']! && ys['G3']! < ys['G1']!,
        isTrue,
        reason: 'menos gols sofridos primeiro: G4(0), G2(1), G3(2), G1(3)');
  });
}
