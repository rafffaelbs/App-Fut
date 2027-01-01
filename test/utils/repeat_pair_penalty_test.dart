import 'dart:math';

import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/utils/repeat_pair_penalty.dart';
import 'package:app_do_fut/utils/team_balancer.dart';
import 'package:flutter_test/flutter_test.dart';

MatchModel _matchWithLineups({
  required String id,
  required String sessionId,
  required DateTime startTime,
  required List<String> teamA,
  required List<String> teamB,
}) {
  return MatchModel(
    id: id,
    sessionId: sessionId,
    startTime: startTime,
    lineups: [
      for (final pid in teamA)
        MatchLineupModel(
          matchId: id,
          playerId: pid,
          team: 'red',
        ),
      for (final pid in teamB)
        MatchLineupModel(
          matchId: id,
          playerId: pid,
          team: 'white',
        ),
    ],
  );
}

void main() {
  group('canonicalPairKey', () {
    test('é simétrica para a ordem dos ids', () {
      expect(canonicalPairKey('ana', 'beto'), canonicalPairKey('beto', 'ana'));
      expect(canonicalPairKey('p1', 'p2'), 'p1|p2');
      expect(canonicalPairKey('p2', 'p1'), 'p1|p2');
    });
  });

  group('countRecentPairs', () {
    test('conta apenas as últimas maxRecentSessions peladas', () {
      final matches = [
        // Sessão antiga (fora da janela quando maxRecentSessions = 2)
        _matchWithLineups(
          id: 'm1',
          sessionId: 's1',
          startTime: DateTime(2026, 1, 1),
          teamA: ['ana', 'beto'],
          teamB: ['caio', 'duda'],
        ),
        // Sessão recente 1
        _matchWithLineups(
          id: 'm2',
          sessionId: 's2',
          startTime: DateTime(2026, 1, 8),
          teamA: ['ana', 'caio'],
          teamB: ['beto', 'duda'],
        ),
        // Sessão recente 2
        _matchWithLineups(
          id: 'm3',
          sessionId: 's3',
          startTime: DateTime(2026, 1, 15),
          teamA: ['ana', 'caio'],
          teamB: ['beto', 'duda'],
        ),
      ];

      final counts = countRecentPairs(matches, maxRecentSessions: 2);

      // Dupla antiga (ana, beto) não entra
      expect(counts[canonicalPairKey('ana', 'beto')], isNull);
      // Dupla recente (ana, caio) apareceu 2 vezes
      expect(counts[canonicalPairKey('ana', 'caio')], 2);
      expect(counts[canonicalPairKey('beto', 'duda')], 2);
    });

    test('suporta partidas com customPlayers quando lineups está vazio', () {
      final match = MatchModel(
        id: 'm1',
        sessionId: 's1',
        startTime: DateTime(2026, 2, 1),
        customPlayers: MatchPlayers(
          red: [
            PlayerModel(id: 'eva', name: 'Eva'),
            PlayerModel(id: 'fael', name: 'Fael'),
          ],
          white: [
            PlayerModel(id: 'gabi', name: 'Gabi'),
            PlayerModel(id: 'hugo', name: 'Hugo'),
          ],
        ),
      );

      final counts = countRecentPairs([match]);
      expect(counts[canonicalPairKey('eva', 'fael')], 1);
      expect(counts[canonicalPairKey('gabi', 'hugo')], 1);
      expect(counts[canonicalPairKey('eva', 'gabi')], isNull);
    });
  });

  group('splitRepeatPenalty & rankSplitsAvoidingRepeatPairs', () {
    test('prefere divisão com menos duplas repetidas entre igualmente equilibradas', () {
      const ana = BalancePlayer('ana', 70);
      const beto = BalancePlayer('beto', 70);
      const caio = BalancePlayer('caio', 70);
      const duda = BalancePlayer('duda', 70);

      final repeatedSplit = SplitResult(
        a: const [ana, beto],
        b: const [caio, duda],
        meanA: 70,
        meanB: 70,
        score: 0.0,
        eliteA: 0,
        eliteB: 0,
      );
      final freshSplit = SplitResult(
        a: const [ana, caio],
        b: const [beto, duda],
        meanA: 70,
        meanB: 70,
        score: 0.0,
        eliteA: 0,
        eliteB: 0,
      );

      final pairCounts = {
        canonicalPairKey('ana', 'beto'): 4,
        canonicalPairKey('caio', 'duda'): 4,
      };

      expect(splitRepeatPenalty(repeatedSplit, pairCounts), 8);
      expect(splitRepeatPenalty(freshSplit, pairCounts), 0);

      final ranked = rankSplitsAvoidingRepeatPairs(
        [repeatedSplit, freshSplit],
        pairCounts,
        count: 2,
      );
      expect(ranked.first.key, freshSplit.key);
      expect(ranked.last.key, repeatedSplit.key);
    });

    test('desempata pelo menor score quando a penalidade é igual', () {
      const a = BalancePlayer('a', 70);
      const b = BalancePlayer('b', 70);
      const c = BalancePlayer('c', 70);
      const d = BalancePlayer('d', 70);

      final worseScore = SplitResult(
        a: const [a, b],
        b: const [c, d],
        meanA: 71,
        meanB: 69,
        score: 0.8,
        eliteA: 0,
        eliteB: 0,
      );
      final betterScore = SplitResult(
        a: const [a, c],
        b: const [b, d],
        meanA: 70,
        meanB: 70,
        score: 0.0,
        eliteA: 0,
        eliteB: 0,
      );

      final ranked = rankSplitsAvoidingRepeatPairs(
        [worseScore, betterScore],
        {canonicalPairKey('a', 'b'): 0},
        count: 2,
      );
      expect(ranked.first.key, betterScore.key);
    });

    test('selectSplitsAvoidingRepeatPairs respeita excludeKeys e reduz repetições', () {
      final pool = const [
        BalancePlayer('ana', 70),
        BalancePlayer('beto', 70),
        BalancePlayer('caio', 70),
        BalancePlayer('duda', 70),
        BalancePlayer('eva', 70),
        BalancePlayer('fael', 70),
      ];

      final pairCounts = {
        canonicalPairKey('ana', 'beto'): 5,
        canonicalPairKey('caio', 'duda'): 5,
      };

      final suggestions = selectSplitsAvoidingRepeatPairs(
        pool,
        pairCounts,
        count: 3,
        random: Random(7),
      );

      expect(suggestions, isNotEmpty);
      final first = suggestions.first;
      expect(splitRepeatPenalty(first, pairCounts), 0);
    });
  });
}
