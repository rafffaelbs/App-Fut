import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/utils/year_retrospective_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ana = PlayerModel(id: 'p1', name: 'Ana');
  final beto = PlayerModel(id: 'p2', name: 'Beto');
  final caio = PlayerModel(id: 'p3', name: 'Caio');
  final davi = PlayerModel(id: 'p4', name: 'Davi');
  final players = [ana, beto, caio, davi];

  final sessions = [
    SessionModel(
      id: 's26a',
      groupId: 'g1',
      title: 'Pelada de Verao',
      sessionDate: DateTime(2026, 2, 10),
    ),
    SessionModel(
      id: 's26b',
      groupId: 'g1',
      title: 'Pelada Final 2026',
      sessionDate: DateTime(2026, 11, 20),
    ),
    SessionModel(
      id: 's27a',
      groupId: 'g1',
      title: 'Abertura 2027',
      sessionDate: DateTime(2027, 1, 5),
    ),
  ];

  MatchLineupModel lineup(String matchId, PlayerModel p, String team) {
    return MatchLineupModel(
      matchId: matchId,
      playerId: p.id,
      team: team,
      player: p,
    );
  }

  final matches = [
    // 2026 - Pelada A: Ana+Beto vencem Caio+Davi por 3x1 (Ana hat-trick, Beto 2A)
    MatchModel(
      id: 'm1',
      sessionId: 's26a',
      startTime: DateTime(2026, 2, 10, 20, 0),
      teamAScore: 3,
      teamBScore: 1,
      lineups: [
        lineup('m1', ana, 'red'),
        lineup('m1', beto, 'red'),
        lineup('m1', caio, 'white'),
        lineup('m1', davi, 'white'),
      ],
      events: [
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p1',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p1',
          assistPlayerId: 'p2',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm1',
          playerId: 'p3',
          eventType: 'goal',
          team: 'white',
        ),
      ],
    ),
    // 2026 - Pelada B: Ana+Beto vencem Caio+Davi por 4x2 (pelada com mais gols)
    MatchModel(
      id: 'm2',
      sessionId: 's26b',
      startTime: DateTime(2026, 11, 20, 20, 0),
      teamAScore: 4,
      teamBScore: 2,
      lineups: [
        lineup('m2', ana, 'red'),
        lineup('m2', beto, 'red'),
        lineup('m2', caio, 'white'),
        lineup('m2', davi, 'white'),
      ],
      events: [
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p2',
          assistPlayerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p2',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p3',
          assistPlayerId: 'p4',
          eventType: 'goal',
          team: 'white',
        ),
        const MatchEventModel(
          matchId: 'm2',
          playerId: 'p4',
          eventType: 'goal',
          team: 'white',
        ),
      ],
    ),
    // 2027 - Abertura: Caio+Ana vencem Beto+Davi por 2x0
    MatchModel(
      id: 'm3',
      sessionId: 's27a',
      startTime: DateTime(2027, 1, 5, 20, 0),
      teamAScore: 2,
      teamBScore: 0,
      lineups: [
        lineup('m3', caio, 'red'),
        lineup('m3', ana, 'red'),
        lineup('m3', beto, 'white'),
        lineup('m3', davi, 'white'),
      ],
      events: [
        const MatchEventModel(
          matchId: 'm3',
          playerId: 'p3',
          assistPlayerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
        const MatchEventModel(
          matchId: 'm3',
          playerId: 'p3',
          eventType: 'goal',
          team: 'red',
        ),
      ],
    ),
  ];

  test('extractAvailableYears retorna anos unicos em ordem decrescente', () {
    final years = extractAvailableYears(matches, sessions: sessions);
    expect(years, [2027, 2026]);
  });

  test('buildYearRetrospective filtra corretamente o ano de 2026', () {
    final retro = buildYearRetrospective(
      matches: matches,
      players: players,
      sessions: sessions,
      year: 2026,
    );

    expect(retro.year, 2026);
    expect(retro.availableYears, [2027, 2026]);

    // Grupo
    final g = retro.group;
    expect(g.totalMatches, 2);
    expect(g.totalSessions, 2);
    expect(g.totalGoals, 10); // (3+1) + (4+2)
    expect(g.totalHatTricks, 1);
    expect(g.topScorer?.playerName, 'Ana');
    expect(g.topScorer?.value, 5);
    expect(g.topAssist?.playerName, 'Beto');
    expect(g.topAssist?.value, 2);
    expect(g.bestDuo?.wins, 2);
    expect(g.bestDuo?.games, 2);
    expect(
      {g.bestDuo!.playerAName, g.bestDuo!.playerBName},
      {'Ana', 'Beto'},
    );
    expect(g.biggestRivalry?.games, 2);
    expect(g.bestSession?.title, 'Pelada Final 2026');
    expect(g.bestSession?.goals, 6);
    expect(g.biggestWin?.scoreRed, 4);
    expect(g.biggestWin?.scoreWhite, 2);
    expect(g.milestones, isNotEmpty);

    // Jogador (Ana em 2026)
    final pAna = retro.playerById('p1')!;
    expect(pAna.matches, 2);
    expect(pAna.wins, 2);
    expect(pAna.losses, 0);
    expect(pAna.goals, 5);
    expect(pAna.assists, 1);
    expect(pAna.hatTricks, 1);
    expect(pAna.bestDuo?.playerBName, 'Beto');
    expect(pAna.bestDuo?.wins, 2);
    expect(pAna.biggestRival, isNotNull);
    expect(pAna.biggestRival!.games, 2);
    expect(pAna.bestSession?.title, 'Pelada de Verao');
    expect(pAna.bestSession?.playerGA, 3);
    expect(pAna.milestones, isNotEmpty);

    // Jogador (Caio em 2026: perdeu 2 para Ana/Beto)
    final pCaio = retro.playerById('p3')!;
    expect(pCaio.losses, 2);
    expect(pCaio.biggestRival?.losses, 2);
    expect(pCaio.biggestRival?.games, 2);
  });

  test('buildYearRetrospective separa dados de 2027 dos de 2026', () {
    final retro = buildYearRetrospective(
      matches: matches,
      players: players,
      sessions: sessions,
      year: 2027,
    );

    expect(retro.group.totalMatches, 1);
    expect(retro.group.totalSessions, 1);
    expect(retro.group.totalGoals, 2);
    expect(retro.group.topScorer?.playerName, 'Caio');
    expect(retro.group.topScorer?.value, 2);
    expect(retro.group.topAssist?.playerName, 'Ana');
    expect(retro.group.topAssist?.value, 1);
  });
}
