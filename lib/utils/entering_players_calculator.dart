import 'dart:math';

import 'player_identity.dart';

/// Cálculo (puro) de quem entra em campo no fim de partida. Espelha o fluxo
/// real de `_processMatchExit` e `_splitWinner` (match_screen.dart).
///
/// Quando [gameCounts] é informado (SH9, fora do modo draft) e a fila não basta
/// para preencher as vagas, quem acabou de sair completa o time: voltam os que
/// têm MENOS jogos na linha nesta pelada, com empate decidido por [random].
class EnteringPlayersCalculator {
  /// Seleciona até [count] jogadores dentre [candidates] (quem acabou de sair),
  /// priorizando quem tem menos jogos na linha em [gameCounts]. Empates são
  /// sorteados com [random] (uma única vez por chamada).
  static List<Map<String, dynamic>> pickReturning({
    required List<Map<String, dynamic>> candidates,
    required int count,
    required Map<String, int> gameCounts,
    Set<String> excludedIds = const {},
    Random? random,
  }) {
    if (count <= 0 || candidates.isEmpty) return [];
    final seen = <String>{};
    final eligible = <Map<String, dynamic>>[];
    for (final p in candidates) {
      if (p['desistiu'] == true) continue;
      final id = playerIdFromObject(p);
      if (excludedIds.contains(id) || !seen.add(id)) continue;
      eligible.add(p);
    }
    if (eligible.isEmpty) return [];
    if (eligible.length <= count) return eligible;

    final rng = random ?? Random();
    final byGames = <int, List<Map<String, dynamic>>>{};
    for (final p in eligible) {
      final games = gameCounts[playerIdFromObject(p)] ?? 0;
      byGames.putIfAbsent(games, () => []).add(p);
    }
    final sortedCounts = byGames.keys.toList()..sort();
    final result = <Map<String, dynamic>>[];
    for (final games in sortedCounts) {
      if (result.length >= count) break;
      final group = List<Map<String, dynamic>>.from(byGames[games]!);
      if (group.length > 1) group.shuffle(rng);
      for (final p in group) {
        if (result.length >= count) break;
        result.add(p);
      }
    }
    return result;
  }

  /// Saída "normal" (tirar um time ou os dois): entram os primeiros da fila
  /// (jogadores presentes que não estão em nenhum time), um para cada vaga.
  ///
  /// Quando [gameCounts] é informado (SH9) e a fila não basta, completa as
  /// vagas com quem acabou de sair ([leavers]), escolhendo os com menos jogos
  /// na linha. Se [teamSize] também for informado, considera vagas abertas no
  /// time que permanece em campo.
  static List<Map<String, dynamic>> forExit({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    required List<Map<String, dynamic>> leavers,
    int? teamSize,
    Map<String, int>? gameCounts,
    Set<String> excludedIds = const {},
    Random? random,
  }) {
    final leavingIds = {for (final p in leavers) playerIdFromObject(p)};
    final int needed;
    if (teamSize != null) {
      final stayRed = teamRed
          .where((p) => !leavingIds.contains(playerIdFromObject(p)))
          .length;
      final stayWhite = teamWhite
          .where((p) => !leavingIds.contains(playerIdFromObject(p)))
          .length;
      final capRed = max(0, teamSize - stayRed);
      final capWhite = max(0, teamSize - stayWhite);
      needed = capRed + capWhite;
    } else {
      needed = leavers.length;
    }
    if (needed <= 0) return [];

    final inField = {
      for (final p in teamRed) playerIdFromObject(p),
      for (final p in teamWhite) playerIdFromObject(p),
      ...excludedIds,
    };
    final result = <Map<String, dynamic>>[];
    for (final p in presentPlayers) {
      if (result.length >= needed) break;
      if (p['desistiu'] == true) continue;
      if (inField.contains(playerIdFromObject(p))) continue;
      result.add(p);
    }

    if (gameCounts != null && result.length < needed) {
      final alreadySelected = {
        for (final p in result) playerIdFromObject(p),
        ...excludedIds,
      };
      final returning = pickReturning(
        candidates: leavers,
        count: needed - result.length,
        gameCounts: gameCounts,
        excludedIds: alreadySelected,
        random: random,
      );
      result.addAll(returning);
    }
    return result;
  }

  /// Dividir o time vencedor: os perdedores vão para o fim da fila e as vagas
  /// (2 times completos menos os vencedores) são preenchidas pela fila e,
  /// se faltar gente, pelos perdedores.
  ///
  /// Quando [gameCounts] é informado (SH9), os perdedores que voltam são os
  /// com menos jogos na linha (empate decidido por [random]). Sem [gameCounts],
  /// mantém a ordem legada.
  static List<Map<String, dynamic>> forSplit({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> winners,
    required List<Map<String, dynamic>> losers,
    required int totalPlayers,
    Map<String, int>? gameCounts,
    Set<String> excludedIds = const {},
    Random? random,
  }) {
    final needed = max(0, 2 * totalPlayers - winners.length);
    if (needed == 0) return [];

    final winnerIds = {for (final p in winners) playerIdFromObject(p)};
    if (gameCounts == null) {
      final loserIds = [for (final p in losers) playerIdFromObject(p)];
      final ordered = List<Map<String, dynamic>>.from(presentPlayers);
      for (final id in loserIds) {
        final i = ordered.indexWhere((e) => playerIdFromObject(e) == id);
        if (i != -1) ordered.add(ordered.removeAt(i));
      }
      return ordered
          .where((p) =>
              p['desistiu'] != true &&
              !winnerIds.contains(playerIdFromObject(p)) &&
              !excludedIds.contains(playerIdFromObject(p)))
          .take(needed)
          .toList();
    }

    final loserIdSet = {for (final p in losers) playerIdFromObject(p)};
    final blocked = {...winnerIds, ...loserIdSet, ...excludedIds};
    final result = <Map<String, dynamic>>[];
    for (final p in presentPlayers) {
      if (result.length >= needed) break;
      if (p['desistiu'] == true) continue;
      if (blocked.contains(playerIdFromObject(p))) continue;
      result.add(p);
    }

    if (result.length < needed) {
      final alreadySelected = {
        for (final p in result) playerIdFromObject(p),
        ...excludedIds,
      };
      final returning = pickReturning(
        candidates: losers,
        count: needed - result.length,
        gameCounts: gameCounts,
        excludedIds: alreadySelected,
        random: random,
      );
      result.addAll(returning);
    }
    return result;
  }
}
