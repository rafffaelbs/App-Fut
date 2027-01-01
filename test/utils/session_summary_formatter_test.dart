import 'package:app_do_fut/utils/session_summary_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildSessionWhatsAppSummary', () {
    test('inclui nome, data, placares, artilheiros, assistências, goleiros e maiores notas', () {
      final matches = [
        {'scoreRed': 3, 'scoreWhite': 1, 'date': '2026-12-19T10:00:00.000'},
        {'scoreRed': 2, 'scoreWhite': 2, 'date': '2026-12-19T10:20:00.000'},
      ];
      final leaderboard = [
        {
          'name': 'Ana',
          'goals': 3,
          'assists': 1,
          'games': 2,
          'wins': 1,
          'draws': 1,
          'losses': 0,
          'nota': 8.9,
        },
        {
          'name': 'Beto',
          'goals': 2,
          'assists': 2,
          'games': 2,
          'wins': 1,
          'draws': 1,
          'losses': 0,
          'nota': 8.5,
        },
        {
          'name': 'Caio',
          'goals': 0,
          'assists': 1,
          'games': 2,
          'wins': 0,
          'draws': 1,
          'losses': 1,
          'nota': 6.4,
        },
      ];
      final gkLeaderboard = [
        {
          'name': 'Dani',
          'games': 2,
          'clean_sheets': 1,
          'conceded': 2,
          'nota': 8.1,
        },
      ];

      final text = buildSessionWhatsAppSummary(
        sessionName: 'Futsal de Sábado',
        sessionDate: DateTime(2026, 12, 19),
        matches: matches,
        leaderboard: leaderboard,
        gkLeaderboard: gkLeaderboard,
      );

      // Nome e data
      expect(text, contains('Futsal de Sábado'));
      expect(text, contains('19/12/2026'));
      expect(text, contains('2 partidas'));

      // Placares
      expect(text, contains('Jogo 1: Vermelho 3 x 1 Branco'));
      expect(text, contains('Jogo 2: Vermelho 2 x 2 Branco'));

      // Artilheiros
      expect(text, contains('Artilheiros:'));
      expect(text, contains('1. Ana — 3 gols'));
      expect(text, contains('2. Beto — 2 gols'));
      expect(text.indexOf('Ana — 3 gols'), lessThan(text.indexOf('Beto — 2 gols')));

      // Assistências
      expect(text, contains('Assistências:'));
      expect(text, contains('1. Beto — 2 assistências'));
      expect(text, contains('Ana — 1 assistência'));
      expect(text, contains('Caio — 1 assistência'));

      // Goleiros
      expect(text, contains('Goleiros:'));
      expect(text, contains('Dani — 2 jogos · 1 CS · 2 GS · Nota 8.1'));

      // Maiores notas
      expect(text, contains('Maiores notas:'));
      expect(text, contains('1. Ana — 8.9'));
      expect(text, contains('2. Beto — 8.5'));
      expect(text, contains('3. Caio — 6.4'));
    });

    test('infere data das partidas e trata ausência de gols, assistências e goleiros', () {
      final text = buildSessionWhatsAppSummary(
        sessionName: '  ',
        matches: [
          {'scoreRed': 0, 'scoreWhite': 0, 'date': '2026-11-05T19:30:00.000'},
        ],
        leaderboard: [
          {
            'name': 'Eva',
            'goals': 0,
            'assists': 0,
            'games': 1,
            'wins': 0,
            'draws': 1,
            'losses': 0,
            'nota': 6.5,
          },
        ],
      );

      expect(text, contains('*Pelada*'));
      expect(text, contains('05/11/2026'));
      expect(text, contains('1 partida'));
      expect(text, contains('Nenhum gol registrado'));
      expect(text, contains('Nenhuma assistência registrada'));
      expect(text, isNot(contains('Goleiros:')));
      expect(text, contains('1. Eva — 6.5'));
    });
  });

  group('helpers de destaque', () {
    test('topScorers e topAssisters ignoram quem tem zero', () {
      final list = [
        {'name': 'A', 'goals': 0, 'assists': 0, 'nota': 7.0},
        {'name': 'B', 'goals': 2, 'assists': 0, 'nota': 7.5},
        {'name': 'C', 'goals': 1, 'assists': 3, 'nota': 8.0},
      ];

      expect(topScorersFromLeaderboard(list).map((p) => p['name']), ['B', 'C']);
      expect(topAssistersFromLeaderboard(list).map((p) => p['name']), ['C']);
    });
  });
}
