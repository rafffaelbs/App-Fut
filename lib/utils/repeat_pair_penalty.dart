import 'dart:math';

import '../models/match_model.dart';
import 'team_balancer.dart';

/// Quantidade padrão de peladas mais recentes consideradas ao contar duplas
/// repetidas para o sorteio.
const int kDefaultRecentSessionsForPairs = 5;

/// Chave canônica (independente da ordem) para um par de jogadores.
String canonicalPairKey(String idA, String idB) =>
    idA.compareTo(idB) <= 0 ? '$idA|$idB' : '$idB|$idA';

/// Conta quantas vezes cada dupla jogou no mesmo time nas últimas
/// [maxRecentSessions] peladas presentes em [matches].
///
/// Funciona com partidas vindas de [MatchModel.lineups] ou
/// [MatchModel.customPlayers].
Map<String, int> countRecentPairs(
  List<MatchModel> matches, {
  int maxRecentSessions = kDefaultRecentSessionsForPairs,
}) {
  if (matches.isEmpty || maxRecentSessions <= 0) return const {};

  // Agrupa partidas por pelada (sessionId).
  final bySession = <String, List<MatchModel>>{};
  final latestBySession = <String, DateTime?>{};

  for (final m in matches) {
    final sid = m.sessionId;
    bySession.putIfAbsent(sid, () => []).add(m);
    final dt = m.startTime;
    final prev = latestBySession[sid];
    if (dt != null && (prev == null || dt.isAfter(prev))) {
      latestBySession[sid] = dt;
    }
  }

  // Ordena sessões da mais recente para a mais antiga.
  // Sessões sem data ficam depois, mantendo a ordem de aparição invertida
  // (mais ao fim da lista tende a ser mais recente).
  final sessionIds = bySession.keys.toList();
  final indexById = {
    for (int i = 0; i < sessionIds.length; i++) sessionIds[i]: i,
  };
  sessionIds.sort((a, b) {
    final da = latestBySession[a];
    final db = latestBySession[b];
    if (da != null && db != null) return db.compareTo(da);
    if (da != null) return -1;
    if (db != null) return 1;
    return indexById[b]!.compareTo(indexById[a]!);
  });

  final selected = sessionIds.take(maxRecentSessions);
  final counts = <String, int>{};

  void addTeamPairs(Set<String> teamIds) {
    final ids = teamIds.where((id) => id.isNotEmpty).toList();
    for (int i = 0; i < ids.length; i++) {
      for (int j = i + 1; j < ids.length; j++) {
        final key = canonicalPairKey(ids[i], ids[j]);
        counts[key] = (counts[key] ?? 0) + 1;
      }
    }
  }

  for (final sid in selected) {
    for (final m in bySession[sid]!) {
      final teamA = <String>{};
      final teamB = <String>{};

      if (m.lineups.isNotEmpty) {
        for (final l in m.lineups) {
          if (l.isTeamA) {
            teamA.add(l.playerId);
          } else if (l.isTeamB) {
            teamB.add(l.playerId);
          }
        }
      } else if (m.customPlayers != null) {
        for (final p in m.customPlayers!.red) {
          teamA.add(p.id);
        }
        for (final p in m.customPlayers!.white) {
          teamB.add(p.id);
        }
      }

      addTeamPairs(teamA);
      addTeamPairs(teamB);
    }
  }

  return counts;
}

/// Penalidade total de duplas repetidas para uma divisão de times.
///
/// Quanto menor o valor, menos duplas recentes ficam juntas no mesmo time.
int splitRepeatPenalty(SplitResult split, Map<String, int> pairCounts) {
  if (pairCounts.isEmpty) return 0;

  int sumForTeam(List<BalancePlayer> team) {
    int total = 0;
    for (int i = 0; i < team.length; i++) {
      for (int j = i + 1; j < team.length; j++) {
        final key = canonicalPairKey(team[i].id, team[j].id);
        total += pairCounts[key] ?? 0;
      }
    }
    return total;
  }

  return sumForTeam(split.a) + sumForTeam(split.b);
}

/// Entre as divisões igualmente equilibradas em [candidates], ordena pela menor
/// repetição de duplas e, em empate, pelo menor desequilíbrio (`score`).
///
/// Se todas estiverem em [excludeKeys], ignora [excludeKeys] para nunca travar.
List<SplitResult> rankSplitsAvoidingRepeatPairs(
  List<SplitResult> candidates,
  Map<String, int> pairCounts, {
  int count = 3,
  Set<String> excludeKeys = const {},
}) {
  if (candidates.isEmpty || count <= 0) return const [];

  final filtered = excludeKeys.isEmpty
      ? candidates
      : candidates.where((c) => !excludeKeys.contains(c.key)).toList();
  final pool = filtered.isNotEmpty ? filtered : candidates;

  final uniqueByKey = <String, SplitResult>{};
  for (final c in pool) {
    uniqueByKey.putIfAbsent(c.key, () => c);
  }
  final ranked = uniqueByKey.values.toList();

  final penalties = {
    for (final s in ranked) s.key: splitRepeatPenalty(s, pairCounts),
  };

  ranked.sort((x, y) {
    final px = penalties[x.key]!;
    final py = penalties[y.key]!;
    if (px != py) return px.compareTo(py);
    return x.score.compareTo(y.score);
  });

  return ranked.take(count).toList();
}

/// Gera sugestões equilibradas via [TeamBalancer.suggest] (mesmo critério de
/// notas e tolerância) e escolhe até [count] divisões com menor repetição de
/// duplas recentes.
List<SplitResult> selectSplitsAvoidingRepeatPairs(
  List<BalancePlayer> pool,
  Map<String, int> pairCounts, {
  int count = 3,
  int candidatePoolSize = 40,
  double tolerance = 1.0,
  Set<String> excludeKeys = const {},
  Random? random,
  BalanceWeights weights = const BalanceWeights(),
}) {
  final candidates = TeamBalancer.suggest(
    pool,
    count: candidatePoolSize,
    tolerance: tolerance,
    excludeKeys: excludeKeys,
    random: random,
    weights: weights,
  );
  if (candidates.isEmpty) return const [];
  if (pairCounts.isEmpty) return candidates.take(count).toList();

  return rankSplitsAvoidingRepeatPairs(
    candidates,
    pairCounts,
    count: count,
    excludeKeys: excludeKeys,
  );
}
