import 'package:app_do_fut/models/match_event_model.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/models/session_model.dart';
import 'package:app_do_fut/utils/year_retrospective_builder.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final ana = PlayerModel(id: 'p1', name: 'Ana', icon: 'assets/ana.png');
  final beto = PlayerModel(id: 'p2', name: 'Beto', icon: 'assets/beto.png');
  final caio = PlayerModel(id: 'p3', name: 'Caio', icon: 'assets/caio.png');
  final davi = PlayerModel(id: 'p4', name: 'Davi', icon: 'assets/davi.png');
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

  test('resolveDefaultRetrospectiveYear respeita janeiro, outros meses e fallback', () {
    expect(
      resolveDefaultRetrospectiveYear([2027, 2026], now: DateTime(2027, 1, 15)),
      2026,
    );
    expect(
      resolveDefaultRetrospectiveYear([2027, 2026], now: DateTime(2027, 6, 15)),
      2027,
    );
    // Sem partidas em 2028 -> fallback para o mais recente (2027)
    expect(
      resolveDefaultRetrospectiveYear([2027, 2026], now: DateTime(2028, 3, 10)),
      2027,
    );
    // Janeiro de 2026 sem partidas em 2025 -> fallback para o mais recente (2027)
    expect(
      resolveDefaultRetrospectiveYear([2027, 2026], now: DateTime(2026, 1, 10)),
      2027,
    );
  });

  test('calcula Top 3 gols/assistencias/G+A, posicoes do jogador, nota media e goleiro', () {
    final gkAna = PlayerModel(id: 'gk1', name: 'Luiza', icon: 'assets/luiza.png');
    final retroMatches = [
      ...matches,
      MatchModel(
        id: 'm_gk',
        sessionId: 's26a',
        startTime: DateTime(2026, 3, 1, 20, 0),
        teamAScore: 2,
        teamBScore: 0,
        lineups: [
          MatchLineupModel(
            matchId: 'm_gk',
            playerId: 'gk1',
            team: 'red',
            isGoalkeeper: true,
            player: gkAna,
          ),
          lineup('m_gk', davi, 'white'),
        ],
        events: const [
          MatchEventModel(
            matchId: 'm_gk',
            playerId: 'gk1',
            eventType: 'goal',
            team: 'red',
          ),
        ],
      ),
    ];

    final retro = buildYearRetrospective(
      matches: retroMatches,
      players: [...players, gkAna],
      sessions: sessions,
      year: 2026,
    );

    // Top 3 do grupo
    expect(retro.group.topScorers.length, 3);
    expect(retro.group.topScorers.first.playerName, 'Ana');
    expect(retro.group.topScorers.first.avatarUrl, 'assets/ana.png');
    expect(retro.group.topAssists.length, 3);
    expect(retro.group.topAssists.first.playerName, 'Beto');
    expect(retro.group.topGA.length, 3);
    expect(retro.group.topGA.first.playerName, 'Ana');
    expect(retro.group.topGA.first.value, 6); // 5G + 1A

    // Posições e nota média da Ana (linha)
    final pAna = retro.playerById('p1')!;
    expect(pAna.goalsRank, 1);
    expect(pAna.gaRank, 1);
    expect(pAna.assistsRank, isNotNull);
    expect(pAna.averageRating, isNotNull);
    expect(pAna.gkGames, 0);
    expect(pAna.gkCleanSheets, 0);

    // Goleira Luiza: 1 jogo no gol, 1 clean sheet, 0 assistências -> assistsRank null
    final pGk = retro.playerById('gk1')!;
    expect(pGk.gkGames, 1);
    expect(pGk.gkCleanSheets, 1);
    expect(pGk.assistsRank, isNull);
    expect(pGk.averageRating, isNotNull);
  });

  test('nao gera placeholders de milestones quando nao ha marcas reais', () {
    final simples = MatchModel(
      id: 'm_simple',
      sessionId: 's_simple',
      startTime: DateTime(2026, 4, 1, 20, 0),
      teamAScore: 1,
      teamBScore: 0,
      lineups: [
        lineup('m_simple', ana, 'red'),
        lineup('m_simple', beto, 'white'),
      ],
      events: const [
        MatchEventModel(
          matchId: 'm_simple',
          playerId: 'p1',
          eventType: 'goal',
          team: 'red',
        ),
      ],
    );

    final retro = buildYearRetrospective(
      matches: [simples],
      players: [ana, beto],
      sessions: [
        SessionModel(
          id: 's_simple',
          groupId: 'g1',
          title: 'Pelada Simples',
          sessionDate: DateTime(2026, 4, 1),
        ),
      ],
      year: 2026,
    );

    expect(retro.playerById('p2')!.goalsRank, isNull);
    expect(retro.playerById('p2')!.assistsRank, isNull);
    expect(retro.playerById('p2')!.gaRank, isNull);
    expect(retro.playerById('p2')!.milestones, isEmpty);
  });
}
