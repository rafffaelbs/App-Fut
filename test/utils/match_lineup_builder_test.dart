import 'package:app_do_fut/utils/constants.dart';
import 'package:app_do_fut/utils/match_lineup_builder.dart';
import 'package:app_do_fut/utils/roster_utils.dart';
import 'package:app_do_fut/utils/stats_calculator.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _player(String id, String name) => {
      'id': id,
      'name': name,
    };

void main() {
  group('buildMatchLineupMaps (R1)', () {
    test(
      'goleiros fora da linha geram 2 lineups com is_goalkeeper=true e contam gk_games=1 sem mínimo de jogos',
      () {
        final red = [_player('p1', 'Ana'), _player('p2', 'Bia')];
        final white = [_player('p3', 'Caio'), _player('p4', 'Davi')];
        final gkRed = _player('gk1', 'Goleiro Vermelho');
        final gkWhite = _player('gk2', 'Goleiro Branco');

        final lineups = buildMatchLineupMaps(
          redPlayers: red,
          whitePlayers: white,
          gkRed: gkRed,
          gkWhite: gkWhite,
        );

        expect(lineups, hasLength(6));

        final gkRows =
            lineups.where((row) => row['is_goalkeeper'] == true).toList();
        expect(gkRows, hasLength(2));
        expect(
          gkRows.map((row) => '${row['team']}:${row['player_id']}').toSet(),
          equals({'red:gk1', 'white:gk2'}),
        );

        final lineRows =
            lineups.where((row) => row['is_goalkeeper'] == false).toList();
        expect(lineRows, hasLength(4));

        // Sem mínimo de jogos: 1 partida já gera gk_games = 1 em stats_calculator.
        final stats = calculateGlobalStats([
          {
            'scoreRed': 2,
            'scoreWhite': 1,
            'events': <Map<String, dynamic>>[],
            'players': {
              'red': red,
              'white': white,
              'gk_red': gkRed,
              'gk_white': gkWhite,
            },
          }
        ]);

        expect(stats['gk1']?['gk_games'], equals(1));
        expect(stats['gk1']?['gk_wins'], equals(1));
        expect(stats['gk2']?['gk_games'], equals(1));
        expect(stats['gk2']?['gk_losses'], equals(1));
        expect(stats['gk1']?['games'], equals(0));
        expect(stats['gk2']?['games'], equals(0));
      },
    );

    test(
      'goleiro que também está na linha vira uma única linha com is_goalkeeper=true (sem duplicar)',
      () {
        final red = [_player('p1', 'Ana'), _player('gk1', 'Goleiro Linha')];
        final white = [_player('p3', 'Caio')];
        final gkRed = _player('gk1', 'Goleiro Linha');
        final gkWhite = _player('gk2', 'Goleiro Branco');

        final lineups = buildMatchLineupMaps(
          redPlayers: red,
          whitePlayers: white,
          gkRed: gkRed,
          gkWhite: gkWhite,
        );

        final gk1Rows =
            lineups.where((row) => row['player_id'] == 'gk1').toList();
        expect(gk1Rows, hasLength(1));
        expect(gk1Rows.first['team'], equals('red'));
        expect(gk1Rows.first['is_goalkeeper'], isTrue);

        final gk2Rows =
            lineups.where((row) => row['player_id'] == 'gk2').toList();
        expect(gk2Rows, hasLength(1));
        expect(gk2Rows.first['team'], equals('white'));
        expect(gk2Rows.first['is_goalkeeper'], isTrue);
      },
    );
  });

  group('Proteção de goleiro ativo fora da linha (R2)', () {
    test('detecta goleiros ativos vermelho e branco', () {
      final gkRed = _player('gk1', 'GK Vermelho');
      final gkWhite = _player('gk2', 'GK Branco');

      expect(
        activeGoalkeeperIds(activeGkRed: gkRed, activeGkWhite: gkWhite),
        equals({'gk1', 'gk2'}),
      );
      expect(
        isActiveGoalkeeperId('gk1', activeGkRed: gkRed, activeGkWhite: gkWhite),
        isTrue,
      );
      expect(
        isActiveGoalkeeperId('gk2', activeGkRed: gkRed, activeGkWhite: gkWhite),
        isTrue,
      );
      expect(
        isActiveGoalkeeperId('p1', activeGkRed: gkRed, activeGkWhite: gkWhite),
        isFalse,
      );
      expect(
        isActiveGoalkeeperId('', activeGkRed: gkRed, activeGkWhite: gkWhite),
        isFalse,
      );
    });

    test('waitingPlayers exclui goleiros ativos via excludedIds', () {
      final p1 = _player('p1', 'Linha Red');
      final p2 = _player('p2', 'Linha White');
      final gkRed = _player('gk1', 'GK Vermelho');
      final gkWhite = _player('gk2', 'GK Branco');
      final fila = _player('p3', 'Fila');

      final gkIds =
          activeGoalkeeperIds(activeGkRed: gkRed, activeGkWhite: gkWhite);
      final waiting = waitingPlayers(
        [p1, p2, gkRed, gkWhite, fila],
        [p1],
        [p2],
        (p) => p['id'] as String,
        excludedIds: gkIds,
      );

      expect(waiting.map((p) => p['id']).toList(), equals(['p3']));
    });
  });

  group('Padrões de require_gk e queue_balance_enabled (R3)', () {
    test('sem chave gravada, ambos ficam desligados', () {
      final resolved = resolveMatchToggleDefaults(
        requireGkPref: null,
        queueBalancePref: null,
      );

      expect(kDefaultRequireGk, isFalse);
      expect(kDefaultQueueBalanceEnabled, isFalse);
      expect(resolved.requireGk, isFalse);
      expect(resolved.queueBalanceEnabled, isFalse);
    });

    test('com chave gravada, respeita o valor salvo', () {
      expect(
        resolveMatchToggleDefaults(
          requireGkPref: true,
          queueBalancePref: true,
        ),
        equals((requireGk: true, queueBalanceEnabled: true)),
      );
      expect(
        resolveMatchToggleDefaults(
          requireGkPref: true,
          queueBalancePref: false,
        ),
        equals((requireGk: true, queueBalanceEnabled: false)),
      );
      expect(
        resolveMatchToggleDefaults(
          requireGkPref: false,
          queueBalancePref: true,
        ),
        equals((requireGk: false, queueBalanceEnabled: true)),
      );
    });
  });
}
