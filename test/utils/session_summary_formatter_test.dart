import 'package:app_do_fut/utils/session_summary_formatter.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('buildSessionWhatsAppSummary', () {
    test('inclui cabeçalho com total de gols, remove placares e segue ordem G+A -> Gols -> Assistências -> Notas -> Goleiros', () {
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

      // Cabeçalho: nome, data, partidas e total de gols
      expect(text, contains('Futsal de Sábado'));
      expect(text, contains('19/12/2026'));
      expect(text, contains('2 partidas'));
      expect(text, contains('8 gols'));

      // Sem placares das partidas
      expect(text, isNot(contains('Placares')));
      expect(text, isNot(contains('Jogo 1')));
      expect(text, isNot(contains('Vermelho')));
      expect(text, isNot(contains('Branco')));

      // Ordem exata das seções
      final idxGa = text.indexOf('*G+A:*');
      final idxGoals = text.indexOf('*Gols:*');
      final idxAssists = text.indexOf('*Assistências:*');
      final idxRatings = text.indexOf('*Notas:*');
      final idxGk = text.indexOf('*Goleiros:*');

      expect(idxGa, greaterThan(-1));
      expect(idxGoals, greaterThan(idxGa));
      expect(idxAssists, greaterThan(idxGoals));
      expect(idxRatings, greaterThan(idxAssists));
      expect(idxGk, greaterThan(idxRatings));

      // Conteúdo de cada seção
      expect(text, contains('1. Ana — 4 (3G + 1A)'));
      expect(text, contains('2. Beto — 4 (2G + 2A)'));
      expect(text, contains('3. Caio — 1 (0G + 1A)'));

      expect(text, contains('1. Ana — 3 gols'));
      expect(text, contains('2. Beto — 2 gols'));
      expect(text.indexOf('Ana — 3 gols'), lessThan(text.indexOf('Beto — 2 gols')));

      expect(text, contains('1. Beto — 2 assistências'));
      expect(text, contains('Ana — 1 assistência'));
      expect(text, contains('Caio — 1 assistência'));

      expect(text, contains('1. Ana — 8.9'));
      expect(text, contains('2. Beto — 8.5'));
      expect(text, contains('3. Caio — 6.4'));

      expect(text, contains('Dani — 2 jogos · 1 CS · 2 GS · Nota 8.1'));
    });

    test('infere data das partidas e omite seções vazias', () {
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
      expect(text, contains('0 gols'));
      expect(text, isNot(contains('*G+A:*')));
      expect(text, isNot(contains('*Gols:*')));
      expect(text, isNot(contains('*Assistências:*')));
      expect(text, isNot(contains('*Goleiros:*')));
      expect(text, isNot(contains('Placares')));
      expect(text, contains('*Notas:*'));
      expect(text, contains('1. Eva — 6.5'));
    });

    test('omite Assistências quando ninguém teve assistência mas mantém G+A, Gols e Notas', () {
      final text = buildSessionWhatsAppSummary(
        sessionName: 'Pelada Rápida',
        sessionDate: DateTime(2026, 12, 20),
        matches: [
          {'scoreRed': 1, 'scoreWhite': 0},
        ],
        leaderboard: [
          {'name': 'Leo', 'goals': 1, 'assists': 0, 'nota': 8.0},
        ],
      );

      expect(text, contains('1 partida · ⚽ 1 gol'));
      expect(text, contains('*G+A:*'));
      expect(text, contains('*Gols:*'));
      expect(text, isNot(contains('*Assistências:*')));
      expect(text, contains('*Notas:*'));
      expect(text, isNot(contains('*Goleiros:*')));
    });
  });

  group('helpers de destaque', () {
    test('totalGoalsFromMatches soma placares das duas equipes', () {
      expect(
        totalGoalsFromMatches([
          {'scoreRed': 3, 'scoreWhite': 2},
          {'team_a_score': 1, 'team_b_score': 4},
        ]),
        10,
      );
    });

    test('topGoalContributions, topScorers e topAssisters ignoram quem tem zero', () {
      final list = [
        {'name': 'A', 'goals': 0, 'assists': 0, 'nota': 7.0},
        {'name': 'B', 'goals': 2, 'assists': 0, 'nota': 7.5},
        {'name': 'C', 'goals': 1, 'assists': 3, 'nota': 8.0},
      ];

      expect(
        topGoalContributionsFromLeaderboard(list).map((p) => p['name']),
        ['C', 'B'],
      );
      expect(topScorersFromLeaderboard(list).map((p) => p['name']), ['B', 'C']);
      expect(topAssistersFromLeaderboard(list).map((p) => p['name']), ['C']);
    });
  });
}
