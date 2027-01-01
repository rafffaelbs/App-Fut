import '../models/match_model.dart';
import '../models/player_model.dart';
import '../models/session_model.dart';
import 'group_history_mapper.dart';
import 'group_milestones_calculator.dart';

class RetroPlayerStat {
  final String playerId;
  final String playerName;
  final String? avatarUrl;
  final int value;
  final int secondaryValue;

  const RetroPlayerStat({
    required this.playerId,
    required this.playerName,
    this.avatarUrl,
    required this.value,
    this.secondaryValue = 0,
  });
}

class RetroPairStat {
  final String playerAId;
  final String playerAName;
  final String playerBId;
  final String playerBName;
  final int games;
  final int wins;
  final int losses;

  const RetroPairStat({
    required this.playerAId,
    required this.playerAName,
    required this.playerBId,
    required this.playerBName,
    required this.games,
    this.wins = 0,
    this.losses = 0,
  });

  double get winRate => games > 0 ? (wins / games) * 100 : 0.0;
}

class RetroSessionHighlight {
  final String sessionId;
  final String title;
  final DateTime date;
  final int matches;
  final int goals;
  final int wins;
  final int playerGoals;
  final int playerAssists;

  const RetroSessionHighlight({
    required this.sessionId,
    required this.title,
    required this.date,
    required this.matches,
    required this.goals,
    this.wins = 0,
    this.playerGoals = 0,
    this.playerAssists = 0,
  });

  int get playerGA => playerGoals + playerAssists;
}

class RetroMatchHighlight {
  final String matchId;
  final String sessionId;
  final DateTime date;
  final int scoreRed;
  final int scoreWhite;

  const RetroMatchHighlight({
    required this.matchId,
    required this.sessionId,
    required this.date,
    required this.scoreRed,
    required this.scoreWhite,
  });

  int get goalDiff => (scoreRed - scoreWhite).abs();
  int get totalGoals => scoreRed + scoreWhite;
}

class RetroWinStreak {
  final String playerId;
  final String playerName;
  final int streak;

  const RetroWinStreak({
    required this.playerId,
    required this.playerName,
    required this.streak,
  });
}

class GroupYearRetrospective {
  final int year;
  final int totalMatches;
  final int totalSessions;
  final int totalGoals;
  final int totalHatTricks;
  final RetroPlayerStat? topScorer;
  final RetroPlayerStat? topAssist;
  final RetroWinStreak? longestWinStreak;
  final RetroMatchHighlight? biggestWin;
  final RetroPairStat? bestDuo;
  final RetroPairStat? biggestRivalry;
  final RetroSessionHighlight? bestSession;
  final List<String> milestones;

  const GroupYearRetrospective({
    required this.year,
    required this.totalMatches,
    required this.totalSessions,
    required this.totalGoals,
    this.totalHatTricks = 0,
    this.topScorer,
    this.topAssist,
    this.longestWinStreak,
    this.biggestWin,
    this.bestDuo,
    this.biggestRivalry,
    this.bestSession,
    this.milestones = const [],
  });

  bool get isEmpty => totalMatches == 0;
  double get avgGoalsPerMatch =>
      totalMatches > 0 ? totalGoals / totalMatches : 0.0;
}

class PlayerYearRetrospective {
  final int year;
  final String playerId;
  final String playerName;
  final String? avatarUrl;
  final int matches;
  final int wins;
  final int draws;
  final int losses;
  final int goals;
  final int assists;
  final int ownGoals;
  final int hatTricks;
  final int longestWinStreak;
  final RetroPairStat? bestDuo;
  final RetroPairStat? biggestRival;
  final RetroSessionHighlight? bestSession;
  final List<String> milestones;

  const PlayerYearRetrospective({
    required this.year,
    required this.playerId,
    required this.playerName,
    this.avatarUrl,
    required this.matches,
    required this.wins,
    required this.draws,
    required this.losses,
    required this.goals,
    required this.assists,
    this.ownGoals = 0,
    this.hatTricks = 0,
    this.longestWinStreak = 0,
    this.bestDuo,
    this.biggestRival,
    this.bestSession,
    this.milestones = const [],
  });

  int get ga => goals + assists;
  double get winRate => matches > 0 ? (wins / matches) * 100 : 0.0;
  bool get isEmpty => matches == 0 && goals == 0 && assists == 0;
}

class YearRetrospective {
  final int year;
  final List<int> availableYears;
  final GroupYearRetrospective group;
  final List<PlayerYearRetrospective> players;

  const YearRetrospective({
    required this.year,
    required this.availableYears,
    required this.group,
    required this.players,
  });

  PlayerYearRetrospective? playerById(String playerId) {
    for (final p in players) {
      if (p.playerId == playerId) return p;
    }
    return null;
  }
}

/// Resolve a data efetiva de uma partida sem depender de `DateTime.now()`.
DateTime? resolveMatchDate(
  MatchModel match,
  Map<String, SessionModel> sessionsById,
) {
  if (match.startTime != null) return match.startTime;
  if (match.endTime != null) return match.endTime;
  final session = sessionsById[match.sessionId];
  return session?.sessionDate;
}

/// Lista todos os anos disponíveis no histórico, em ordem decrescente.
List<int> extractAvailableYears(
  List<MatchModel> matches, {
  List<SessionModel> sessions = const [],
}) {
  final sessionsById = {for (final s in sessions) s.id: s};
  final years = <int>{};
  for (final m in matches) {
    final dt = resolveMatchDate(m, sessionsById);
    if (dt != null) years.add(dt.year);
  }
  final sorted = years.toList()..sort((a, b) => b.compareTo(a));
  return sorted;
}

/// Constrói a retrospectiva completa (grupo + jogadores) para um ano específico.
///
/// Usa apenas os dados do histórico salvo e `computeGroupMilestones`, sem
/// alterar fórmulas de nenhum `*_calculator.dart`.
YearRetrospective buildYearRetrospective({
  required List<MatchModel> matches,
  required List<PlayerModel> players,
  List<SessionModel> sessions = const [],
  int? year,
}) {
  final sessionsById = {for (final s in sessions) s.id: s};
  final availableYears = extractAvailableYears(matches, sessions: sessions);
  final targetYear =
      year ?? (availableYears.isNotEmpty ? availableYears.first : DateTime.now().year);

  final namesById = <String, String>{
    for (final p in players) p.id: p.name,
  };
  final avatarsById = <String, String?>{
    for (final p in players) p.id: p.avatarUrl,
  };

  // Filtra e ordena cronologicamente as partidas do ano selecionado.
  final yearMatches = <_DatedMatch>[];
  for (final m in matches) {
    final dt = resolveMatchDate(m, sessionsById);
    if (dt == null || dt.year != targetYear) continue;
    yearMatches.add(_DatedMatch(match: m, date: dt));
  }
  yearMatches.sort((a, b) => a.date.compareTo(b.date));

  final activeSessionIds = <String>{};
  int totalGoals = 0;
  int totalHatTricks = 0;
  RetroMatchHighlight? biggestWin;

  // Acumuladores por jogador.
  final pStats = <String, _PlayerAcc>{};
  _PlayerAcc accFor(String id, {String? fallbackName}) {
    return pStats.putIfAbsent(
      id,
      () => _PlayerAcc(
        id: id,
        name: namesById[id] ?? fallbackName ?? id,
        avatarUrl: avatarsById[id],
      ),
    );
  }

  // Acumuladores de duplas (mesmo time) e rivalidades (times opostos).
  final pairDuos = <String, _PairAcc>{};
  final pairRivals = <String, _PairAcc>{};

  // Acumuladores de peladas (sessões).
  final sessionAggs = <String, _SessionAcc>{};

  String pairKey(String a, String b) =>
      a.compareTo(b) <= 0 ? '$a|$b' : '$b|$a';

  for (final entry in yearMatches) {
    final m = entry.match;
    final dt = entry.date;
    final sid = m.sessionId.isNotEmpty ? m.sessionId : 'session_${dt.year}_${dt.month}_${dt.day}';
    activeSessionIds.add(sid);

    final matchGoalsTotal = m.teamAScore + m.teamBScore;
    totalGoals += matchGoalsTotal;

    final diff = (m.teamAScore - m.teamBScore).abs();
    if (biggestWin == null ||
        diff > biggestWin.goalDiff ||
        (diff == biggestWin.goalDiff && matchGoalsTotal > biggestWin.totalGoals)) {
      biggestWin = RetroMatchHighlight(
        matchId: m.id,
        sessionId: sid,
        date: dt,
        scoreRed: m.teamAScore,
        scoreWhite: m.teamBScore,
      );
    }

    final sessionInfo = sessionsById[m.sessionId];
    final sAcc = sessionAggs.putIfAbsent(
      sid,
      () => _SessionAcc(
        sessionId: sid,
        title: (sessionInfo != null && sessionInfo.title.trim().isNotEmpty)
            ? sessionInfo.title.trim()
            : 'Pelada ${dt.day.toString().padLeft(2, '0')}/${dt.month.toString().padLeft(2, '0')}',
        date: sessionInfo?.sessionDate ?? dt,
      ),
    );
    sAcc.matches += 1;
    sAcc.goals += matchGoalsTotal;

    // Extrai elencos (lineups ou customPlayers).
    final redIds = <String>{};
    final whiteIds = <String>{};
    if (m.lineups.isNotEmpty) {
      for (final l in m.lineups) {
        if (l.playerId.isEmpty) continue;
        if (l.player != null && !namesById.containsKey(l.playerId)) {
          namesById[l.playerId] = l.player!.name;
        }
        if (l.player?.avatarUrl != null && avatarsById[l.playerId] == null) {
          avatarsById[l.playerId] = l.player!.avatarUrl;
        }
        if (l.isTeamA) {
          redIds.add(l.playerId);
        } else if (l.isTeamB) {
          whiteIds.add(l.playerId);
        }
      }
    } else if (m.customPlayers != null) {
      for (final p in m.customPlayers!.red) {
        if (p.id.isNotEmpty) {
          namesById.putIfAbsent(p.id, () => p.name);
          redIds.add(p.id);
        }
      }
      if (m.customPlayers!.gkRed != null && m.customPlayers!.gkRed!.id.isNotEmpty) {
        final p = m.customPlayers!.gkRed!;
        namesById.putIfAbsent(p.id, () => p.name);
        redIds.add(p.id);
      }
      for (final p in m.customPlayers!.white) {
        if (p.id.isNotEmpty) {
          namesById.putIfAbsent(p.id, () => p.name);
          whiteIds.add(p.id);
        }
      }
      if (m.customPlayers!.gkWhite != null &&
          m.customPlayers!.gkWhite!.id.isNotEmpty) {
        final p = m.customPlayers!.gkWhite!;
        namesById.putIfAbsent(p.id, () => p.name);
        whiteIds.add(p.id);
      }
    }

    final redWon = m.teamAScore > m.teamBScore;
    final whiteWon = m.teamBScore > m.teamAScore;

    // Eventos da partida.
    final goalsInMatch = <String, int>{};
    for (final ev in m.events) {
      if (ev.isGoal && ev.playerId.isNotEmpty) {
        final p = accFor(ev.playerId, fallbackName: ev.player?.name);
        p.goals += 1;
        goalsInMatch[ev.playerId] = (goalsInMatch[ev.playerId] ?? 0) + 1;
        sAcc.playerGoals[ev.playerId] =
            (sAcc.playerGoals[ev.playerId] ?? 0) + 1;

        final aid = ev.assistPlayerId;
        if (aid != null && aid.isNotEmpty) {
          final a = accFor(aid, fallbackName: ev.assistPlayer?.name);
          a.assists += 1;
          sAcc.playerAssists[aid] = (sAcc.playerAssists[aid] ?? 0) + 1;
        }
      } else if (ev.isOwnGoal && ev.playerId.isNotEmpty) {
        final p = accFor(ev.playerId, fallbackName: ev.player?.name);
        p.ownGoals += 1;
      }
    }

    for (final gEntry in goalsInMatch.entries) {
      if (gEntry.value >= 3) {
        accFor(gEntry.key).hatTricks += 1;
        totalHatTricks += 1;
      }
    }

    // Participações e sequências.
    void registerPlayerResult(String pid, {required bool won, required bool lost}) {
      final p = accFor(pid);
      p.matches += 1;
      sAcc.playerMatches[pid] = (sAcc.playerMatches[pid] ?? 0) + 1;
      if (won) {
        p.wins += 1;
        p.currentStreak += 1;
        if (p.currentStreak > p.longestStreak) {
          p.longestStreak = p.currentStreak;
        }
        sAcc.playerWins[pid] = (sAcc.playerWins[pid] ?? 0) + 1;
      } else if (lost) {
        p.losses += 1;
        p.currentStreak = 0;
      } else {
        p.draws += 1;
        p.currentStreak = 0;
      }
    }

    for (final pid in redIds) {
      registerPlayerResult(pid, won: redWon, lost: whiteWon);
    }
    for (final pid in whiteIds) {
      registerPlayerResult(pid, won: whiteWon, lost: redWon);
    }

    // Duplas do mesmo time.
    void registerDuos(List<String> team, {required bool won, required bool lost}) {
      for (var i = 0; i < team.length; i++) {
        for (var j = i + 1; j < team.length; j++) {
          final a = team[i];
          final b = team[j];
          final k = pairKey(a, b);
          final first = a.compareTo(b) <= 0 ? a : b;
          final second = a.compareTo(b) <= 0 ? b : a;
          final acc = pairDuos.putIfAbsent(
            k,
            () => _PairAcc(first, second),
          );
          acc.games += 1;
          if (won) acc.wins += 1;
          if (lost) acc.losses += 1;
        }
      }
    }

    registerDuos(redIds.toList(), won: redWon, lost: whiteWon);
    registerDuos(whiteIds.toList(), won: whiteWon, lost: redWon);

    // Rivalidades (adversários diretos na partida).
    for (final rId in redIds) {
      for (final wId in whiteIds) {
        final k = pairKey(rId, wId);
        final first = rId.compareTo(wId) <= 0 ? rId : wId;
        final second = rId.compareTo(wId) <= 0 ? wId : rId;
        final acc = pairRivals.putIfAbsent(
          k,
          () => _PairAcc(first, second),
        );
        acc.games += 1;
        if (redWon) {
          if (first == rId) {
            acc.firstWins += 1;
          } else {
            acc.secondWins += 1;
          }
        } else if (whiteWon) {
          if (first == wId) {
            acc.firstWins += 1;
          } else {
            acc.secondWins += 1;
          }
        }
      }
    }
  }

  // Marcas históricas calculadas pelo helper existente do app, filtradas pelo ano.
  final legacyHistory = mapMatchesToLegacyHistory(matches, players);
  final allMilestones = computeGroupMilestones(
    allHistory: legacyHistory,
    sessions: sessions,
    players: players,
  );
  final yearMilestones = allMilestones
      .where((ms) => ms.date.year == targetYear)
      .toList();

  // Artilheiro e garçom do grupo.
  RetroPlayerStat? topScorer;
  RetroPlayerStat? topAssist;
  RetroWinStreak? longestWinStreak;

  for (final p in pStats.values) {
    if (p.goals > 0 &&
        (topScorer == null ||
            p.goals > topScorer.value ||
            (p.goals == topScorer.value && p.assists > topScorer.secondaryValue))) {
      topScorer = RetroPlayerStat(
        playerId: p.id,
        playerName: p.name,
        avatarUrl: p.avatarUrl,
        value: p.goals,
        secondaryValue: p.assists,
      );
    }
    if (p.assists > 0 &&
        (topAssist == null ||
            p.assists > topAssist.value ||
            (p.assists == topAssist.value && p.goals > topAssist.secondaryValue))) {
      topAssist = RetroPlayerStat(
        playerId: p.id,
        playerName: p.name,
        avatarUrl: p.avatarUrl,
        value: p.assists,
        secondaryValue: p.goals,
      );
    }
    if (p.longestStreak > 0 &&
        (longestWinStreak == null || p.longestStreak > longestWinStreak.streak)) {
      longestWinStreak = RetroWinStreak(
        playerId: p.id,
        playerName: p.name,
        streak: p.longestStreak,
      );
    }
  }

  // Melhor dupla do grupo (mais vitórias juntas; desempate por mais jogos).
  RetroPairStat? groupBestDuo;
  for (final pair in pairDuos.values) {
    if (groupBestDuo == null ||
        pair.wins > groupBestDuo.wins ||
        (pair.wins == groupBestDuo.wins && pair.games > groupBestDuo.games)) {
      groupBestDuo = RetroPairStat(
        playerAId: pair.first,
        playerAName: namesById[pair.first] ?? pair.first,
        playerBId: pair.second,
        playerBName: namesById[pair.second] ?? pair.second,
        games: pair.games,
        wins: pair.wins,
        losses: pair.losses,
      );
    }
  }

  // Maior rivalidade do grupo (mais confrontos diretos).
  RetroPairStat? groupBiggestRivalry;
  for (final pair in pairRivals.values) {
    if (groupBiggestRivalry == null || pair.games > groupBiggestRivalry.games) {
      groupBiggestRivalry = RetroPairStat(
        playerAId: pair.first,
        playerAName: namesById[pair.first] ?? pair.first,
        playerBId: pair.second,
        playerBName: namesById[pair.second] ?? pair.second,
        games: pair.games,
        wins: pair.firstWins,
        losses: pair.secondWins,
      );
    }
  }

  // Melhor pelada do grupo (mais gols; desempate por mais partidas).
  RetroSessionHighlight? groupBestSession;
  for (final s in sessionAggs.values) {
    if (groupBestSession == null ||
        s.goals > groupBestSession.goals ||
        (s.goals == groupBestSession.goals &&
            s.matches > groupBestSession.matches)) {
      groupBestSession = RetroSessionHighlight(
        sessionId: s.sessionId,
        title: s.title,
        date: s.date,
        matches: s.matches,
        goals: s.goals,
      );
    }
  }

  // Marcas do grupo no ano.
  final groupMilestoneTexts = <String>[
    for (final ms in yearMilestones.take(6)) ms.title,
  ];
  if (groupMilestoneTexts.isEmpty && yearMatches.isNotEmpty) {
    groupMilestoneTexts.add(
      '${yearMatches.length} partida${yearMatches.length == 1 ? '' : 's'} disputada${yearMatches.length == 1 ? '' : 's'} em $targetYear',
    );
    groupMilestoneTexts.add(
      '$totalGoals gol${totalGoals == 1 ? '' : 's'} marcado${totalGoals == 1 ? '' : 's'} na temporada',
    );
    if (totalHatTricks > 0) {
      groupMilestoneTexts.add(
        '$totalHatTricks hat-trick${totalHatTricks == 1 ? '' : 's'} no ano',
      );
    }
  } else if (totalHatTricks > 0 && groupMilestoneTexts.length < 6) {
    groupMilestoneTexts.add(
      '$totalHatTricks hat-trick${totalHatTricks == 1 ? '' : 's'} no ano',
    );
  }

  // Retrospectiva individual de cada jogador.
  final playerRetros = <PlayerYearRetrospective>[];
  for (final p in pStats.values) {
    // Melhor dupla do jogador.
    RetroPairStat? bestDuo;
    for (final pair in pairDuos.values) {
      if (pair.first != p.id && pair.second != p.id) continue;
      final partnerId = pair.first == p.id ? pair.second : pair.first;
      final partnerName = namesById[partnerId] ?? partnerId;
      if (bestDuo == null ||
          pair.wins > bestDuo.wins ||
          (pair.wins == bestDuo.wins && pair.games > bestDuo.games)) {
        bestDuo = RetroPairStat(
          playerAId: p.id,
          playerAName: p.name,
          playerBId: partnerId,
          playerBName: partnerName,
          games: pair.games,
          wins: pair.wins,
          losses: pair.losses,
        );
      }
    }

    // Maior rival do jogador (prioriza quem mais perdeu contra; desempate por mais jogos contra).
    RetroPairStat? biggestRival;
    for (final pair in pairRivals.values) {
      if (pair.first != p.id && pair.second != p.id) continue;
      final isFirst = pair.first == p.id;
      final rivalId = isFirst ? pair.second : pair.first;
      final rivalName = namesById[rivalId] ?? rivalId;
      final myWins = isFirst ? pair.firstWins : pair.secondWins;
      final myLosses = isFirst ? pair.secondWins : pair.firstWins;
      if (biggestRival == null ||
          myLosses > biggestRival.losses ||
          (myLosses == biggestRival.losses && pair.games > biggestRival.games)) {
        biggestRival = RetroPairStat(
          playerAId: p.id,
          playerAName: p.name,
          playerBId: rivalId,
          playerBName: rivalName,
          games: pair.games,
          wins: myWins,
          losses: myLosses,
        );
      }
    }

    // Melhor pelada do jogador (por G+A, desempate por vitórias e gols).
    RetroSessionHighlight? bestSession;
    for (final s in sessionAggs.values) {
      final matchesInSession = s.playerMatches[p.id] ?? 0;
      if (matchesInSession == 0) continue;
      final g = s.playerGoals[p.id] ?? 0;
      final a = s.playerAssists[p.id] ?? 0;
      final w = s.playerWins[p.id] ?? 0;
      final ga = g + a;
      if (bestSession == null ||
          ga > bestSession.playerGA ||
          (ga == bestSession.playerGA && w > bestSession.wins) ||
          (ga == bestSession.playerGA &&
              w == bestSession.wins &&
              g > bestSession.playerGoals)) {
        bestSession = RetroSessionHighlight(
          sessionId: s.sessionId,
          title: s.title,
          date: s.date,
          matches: matchesInSession,
          goals: s.goals,
          wins: w,
          playerGoals: g,
          playerAssists: a,
        );
      }
    }

    // Marcas do jogador no ano.
    final pMilestones = <String>[
      for (final ms in yearMilestones.where((m) => m.playerId == p.id).take(4))
        ms.title,
    ];
    if (p.hatTricks > 0) {
      pMilestones.add(
        '${p.hatTricks} hat-trick${p.hatTricks == 1 ? '' : 's'} em $targetYear',
      );
    }
    if (p.longestStreak >= 3) {
      pMilestones.add('Sequência de ${p.longestStreak} vitórias seguidas');
    }
    if (pMilestones.isEmpty && p.matches > 0) {
      pMilestones.add('${p.matches} jogo${p.matches == 1 ? '' : 's'} em $targetYear');
      if (p.goals > 0) {
        pMilestones.add('${p.goals} gol${p.goals == 1 ? '' : 's'} marcado${p.goals == 1 ? '' : 's'}');
      }
      if (p.assists > 0) {
        pMilestones.add(
          '${p.assists} assistência${p.assists == 1 ? '' : 's'}',
        );
      }
    }

    playerRetros.add(
      PlayerYearRetrospective(
        year: targetYear,
        playerId: p.id,
        playerName: p.name,
        avatarUrl: p.avatarUrl,
        matches: p.matches,
        wins: p.wins,
        draws: p.draws,
        losses: p.losses,
        goals: p.goals,
        assists: p.assists,
        ownGoals: p.ownGoals,
        hatTricks: p.hatTricks,
        longestWinStreak: p.longestStreak,
        bestDuo: bestDuo,
        biggestRival: biggestRival,
        bestSession: bestSession,
        milestones: pMilestones,
      ),
    );
  }

  playerRetros.sort((a, b) {
    final cmpGA = b.ga.compareTo(a.ga);
    if (cmpGA != 0) return cmpGA;
    return b.wins.compareTo(a.wins);
  });

  final groupRetro = GroupYearRetrospective(
    year: targetYear,
    totalMatches: yearMatches.length,
    totalSessions: activeSessionIds.length,
    totalGoals: totalGoals,
    totalHatTricks: totalHatTricks,
    topScorer: topScorer,
    topAssist: topAssist,
    longestWinStreak: longestWinStreak,
    biggestWin: biggestWin,
    bestDuo: groupBestDuo,
    biggestRivalry: groupBiggestRivalry,
    bestSession: groupBestSession,
    milestones: groupMilestoneTexts,
  );

  return YearRetrospective(
    year: targetYear,
    availableYears: availableYears,
    group: groupRetro,
    players: playerRetros,
  );
}

class _DatedMatch {
  final MatchModel match;
  final DateTime date;
  const _DatedMatch({required this.match, required this.date});
}

class _PlayerAcc {
  final String id;
  final String name;
  final String? avatarUrl;
  int matches = 0;
  int wins = 0;
  int draws = 0;
  int losses = 0;
  int goals = 0;
  int assists = 0;
  int ownGoals = 0;
  int hatTricks = 0;
  int currentStreak = 0;
  int longestStreak = 0;

  _PlayerAcc({required this.id, required this.name, this.avatarUrl});
}

class _PairAcc {
  final String first;
  final String second;
  int games = 0;
  int wins = 0;
  int losses = 0;
  int firstWins = 0;
  int secondWins = 0;

  _PairAcc(this.first, this.second);
}

class _SessionAcc {
  final String sessionId;
  final String title;
  final DateTime date;
  int matches = 0;
  int goals = 0;
  final Map<String, int> playerMatches = {};
  final Map<String, int> playerGoals = {};
  final Map<String, int> playerAssists = {};
  final Map<String, int> playerWins = {};

  _SessionAcc({
    required this.sessionId,
    required this.title,
    required this.date,
  });
}
