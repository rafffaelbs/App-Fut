import 'dart:math';

import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/utils/bench_time_calculator.dart';
import 'package:app_do_fut/utils/entering_players_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> p(String id, {bool desistiu = false}) =>
    {'id': id, 'name': id, if (desistiu) 'desistiu': true};

List<String> ids(List<Map<String, dynamic>> l) =>
    l.map((e) => e['id'] as String).toList();

void main() {
  final red = [p('A'), p('B'), p('C'), p('D')];
  final white = [p('E'), p('F'), p('G'), p('H')];

  test('8 jogadores, tirar o Branco: ninguém entra (sem SH9 / draft)', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [...red, ...white],
      teamRed: red,
      teamWhite: white,
      leavers: white,
    );
    expect(r, isEmpty);
  });

  test('fila menor que quem sai: entra só quem existe (sem SH9 / draft)', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [...red, ...white, p('I'), p('J')],
      teamRed: red,
      teamWhite: white,
      leavers: white,
    );
    expect(ids(r), ['I', 'J']);
  });

  test('fila maior: entram só os primeiros; desistente nunca entra', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [
        ...red, ...white, p('I', desistiu: true), p('J'), p('K'), p('L'),
        p('M'), p('N')
      ],
      teamRed: red,
      teamWhite: white,
      leavers: white,
    );
    expect(ids(r), ['J', 'K', 'L', 'M']);
  });

  test('sair os 2 times com fila vazia: lista vazia (sem SH9 / draft)', () {
    final r = EnteringPlayersCalculator.forExit(
      presentPlayers: [...red, ...white],
      teamRed: red,
      teamWhite: white,
      leavers: [...red, ...white],
    );
    expect(r, isEmpty);
  });

  test('dividir vencedor: fila primeiro, depois perdedores (sem SH9)', () {
    final r = EnteringPlayersCalculator.forSplit(
      presentPlayers: [...red, ...white, p('I'), p('J')],
      winners: red,
      losers: white,
      totalPlayers: 4,
    );
    // vagas = 8 - 4 = 4: I, J e depois os 2 primeiros perdedores
    expect(ids(r), ['I', 'J', 'E', 'F']);
  });

  test('dividir vencedor sem fila: só perdedores, em ordem (sem SH9)', () {
    final r = EnteringPlayersCalculator.forSplit(
      presentPlayers: [...red, ...white],
      winners: red,
      losers: white,
      totalPlayers: 4,
    );
    expect(ids(r), ['E', 'F', 'G', 'H']);
  });

  group('SH9 - completar time com quem acabou de sair (times de 5)', () {
    final red5 = [p('R1'), p('R2'), p('R3'), p('R4'), p('R5')];
    final white5 = [p('W1'), p('W2'), p('W3'), p('W4'), p('W5')];

    test('12 presentes, sai um time: entram 2 da fila e voltam 3 com menos jogos',
        () {
      final queue = [p('Q1'), p('Q2')];
      final counts = {
        'W1': 3,
        'W2': 1,
        'W3': 4,
        'W4': 1,
        'W5': 2,
      };
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5, ...queue],
        teamRed: red5,
        teamWhite: white5,
        leavers: white5,
        teamSize: 5,
        gameCounts: counts,
        random: Random(42),
      );
      expect(r.length, 5);
      expect(ids(r).take(2).toList(), ['Q1', 'Q2']);
      expect(ids(r).skip(2).toSet(), {'W2', 'W4', 'W5'});
    });

    test('10 presentes (fila vazia): sai um time e os mesmos 5 voltam', () {
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5],
        teamRed: red5,
        teamWhite: white5,
        leavers: white5,
        teamSize: 5,
        gameCounts: const {'W1': 1, 'W2': 1, 'W3': 1, 'W4': 1, 'W5': 1},
        random: Random(1),
      );
      expect(ids(r).toSet(), {'W1', 'W2', 'W3', 'W4', 'W5'});
    });

    test('10 presentes (fila vazia): saem os dois e os 10 voltam', () {
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5],
        teamRed: red5,
        teamWhite: white5,
        leavers: [...red5, ...white5],
        teamSize: 5,
        gameCounts: const {},
        random: Random(1),
      );
      expect(r.length, 10);
      expect(
        ids(r).toSet(),
        {'R1', 'R2', 'R3', 'R4', 'R5', 'W1', 'W2', 'W3', 'W4', 'W5'},
      );
    });

    test('14 presentes, saem os dois: entram 4 da fila e voltam 6 com menos jogos',
        () {
      final queue = [p('Q1'), p('Q2'), p('Q3'), p('Q4')];
      final counts = {
        'R1': 1,
        'R2': 1,
        'R3': 1,
        'R4': 3,
        'R5': 3,
        'W1': 1,
        'W2': 2,
        'W3': 2,
        'W4': 4,
        'W5': 4,
      };
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5, ...queue],
        teamRed: red5,
        teamWhite: white5,
        leavers: [...red5, ...white5],
        teamSize: 5,
        gameCounts: counts,
        random: Random(7),
      );
      expect(r.length, 10);
      expect(ids(r).take(4).toList(), ['Q1', 'Q2', 'Q3', 'Q4']);
      expect(
        ids(r).skip(4).toSet(),
        {'R1', 'R2', 'R3', 'W1', 'W2', 'W3'},
      );
    });

    test('empate em jogos: mesmo Random produz resultado idêntico', () {
      final queue = [p('Q1'), p('Q2')];
      final counts = {for (final pl in white5) pl['id'] as String: 2};
      final r1 = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5, ...queue],
        teamRed: red5,
        teamWhite: white5,
        leavers: white5,
        teamSize: 5,
        gameCounts: counts,
        random: Random(99),
      );
      final r2 = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5, ...queue],
        teamRed: red5,
        teamWhite: white5,
        leavers: white5,
        teamSize: 5,
        gameCounts: counts,
        random: Random(99),
      );
      expect(ids(r1), ids(r2));
    });

    test('dividir o vencedor com fila curta: escolhe perdedores com menos jogos',
        () {
      final queue = [p('Q1'), p('Q2')];
      final counts = {
        'W1': 4,
        'W2': 0,
        'W3': 3,
        'W4': 1,
        'W5': 1,
      };
      final r = EnteringPlayersCalculator.forSplit(
        presentPlayers: [...red5, ...white5, ...queue],
        winners: red5,
        losers: white5,
        totalPlayers: 5,
        gameCounts: counts,
        random: Random(5),
      );
      expect(r.length, 5);
      expect(ids(r).take(2).toList(), ['Q1', 'Q2']);
      expect(ids(r).skip(2).toSet(), {'W2', 'W4', 'W5'});
    });

    test('15 presentes: fila basta, ninguém de quem saiu volta', () {
      final queue = [p('Q1'), p('Q2'), p('Q3'), p('Q4'), p('Q5')];
      final counts = {for (final pl in white5) pl['id'] as String: 0};
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...white5, ...queue],
        teamRed: red5,
        teamWhite: white5,
        leavers: white5,
        teamSize: 5,
        gameCounts: counts,
        random: Random(1),
      );
      expect(ids(r), ['Q1', 'Q2', 'Q3', 'Q4', 'Q5']);
    });

    test('time que fica está incompleto: também completa vagas', () {
      final red4 = [p('R1'), p('R2'), p('R3'), p('R4')];
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red4, ...white5, p('Q1')],
        teamRed: red4,
        teamWhite: white5,
        leavers: white5,
        teamSize: 5,
        gameCounts: const {'W1': 1, 'W2': 1, 'W3': 1, 'W4': 1, 'W5': 1},
        random: Random(3),
      );
      // 1 vaga no vermelho + 5 vagas no branco = 6 vagas (1 da fila + 5 que voltam)
      expect(r.length, 6);
      expect(ids(r).first, 'Q1');
      expect(ids(r).skip(1).toSet(), {'W1', 'W2', 'W3', 'W4', 'W5'});
    });

    test('desistente nunca volta para completar time', () {
      final whiteWithQuit = [
        p('W1', desistiu: true),
        p('W2'),
        p('W3'),
        p('W4'),
        p('W5'),
      ];
      final r = EnteringPlayersCalculator.forExit(
        presentPlayers: [...red5, ...whiteWithQuit],
        teamRed: red5,
        teamWhite: whiteWithQuit,
        leavers: whiteWithQuit,
        teamSize: 5,
        gameCounts: const {'W1': 0, 'W2': 5, 'W3': 5, 'W4': 5, 'W5': 5},
        random: Random(1),
      );
      expect(ids(r), isNot(contains('W1')));
      expect(ids(r).toSet(), {'W2', 'W3', 'W4', 'W5'});
    });

    test('partida no gol não conta na SH9, mas continua no tempo de banco', () {
      final now = DateTime(2026, 12, 30, 20, 0);
      final fromModel = FinishedMatchInfo.fromMatchModel(
        MatchModel(
          id: 'm1',
          sessionId: 's1',
          teamAScore: 1,
          teamBScore: 0,
          endTime: now,
          lineups: [
            const MatchLineupModel(
              matchId: 'm1',
              playerId: 'W1',
              team: 'red',
              isGoalkeeper: false,
            ),
            const MatchLineupModel(
              matchId: 'm1',
              playerId: 'W2',
              team: 'red',
              isGoalkeeper: true,
            ),
          ],
        ),
      );
      final fromMap = FinishedMatchInfo.fromMap({
        'match_id': 'm2',
        'date': now.add(const Duration(minutes: 10)).toIso8601String(),
        'players': {
          'red': [
            {'id': 'W1', 'name': 'W1'},
          ],
          'white': [
            {'id': 'W3', 'name': 'W3'},
          ],
          'gk_red': {'id': 'W2', 'name': 'W2'},
          'gk_white': {'id': 'W4', 'name': 'W4'},
        },
      });

      final counts = FinishedMatchInfo.countOutfieldGames([fromModel, fromMap]);
      expect(counts['W1'], 2);
      expect(counts['W3'], 1);
      expect(counts['W2'] ?? 0, 0);
      expect(counts['W4'] ?? 0, 0);

      // Tempo de banco continua considerando goleiros como tendo jogado.
      final benchW2 = BenchTimeCalculator.calculate(
        playerId: 'W2',
        finishedMatches: [fromModel, fromMap],
      );
      expect(benchW2.hasPlayed, isTrue);
      expect(benchW2.completedMatchesSinceLastPlayed, 0);
    });
  });
}
