import 'player_identity.dart';

/// Cálculo (puro) de quem entra em campo no fim de partida. Espelha o fluxo
/// real de `_processMatchExit` e `_splitWinner` (match_screen.dart), que NÃO
/// mudam: quem já está em algum time nunca entra, quem desistiu nunca entra.
class EnteringPlayersCalculator {
  /// Saída "normal" (tirar um time ou os dois): entram os primeiros da fila
  /// (jogadores presentes que não estão em nenhum time), um para cada vaga.
  static List<Map<String, dynamic>> forExit({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> teamRed,
    required List<Map<String, dynamic>> teamWhite,
    required List<Map<String, dynamic>> leavers,
  }) {
    final inField = {
      for (final p in teamRed) playerIdFromObject(p),
      for (final p in teamWhite) playerIdFromObject(p),
    };
    final result = <Map<String, dynamic>>[];
    for (final p in presentPlayers) {
      if (result.length >= leavers.length) break;
      if (p['desistiu'] == true) continue;
      if (inField.contains(playerIdFromObject(p))) continue;
      result.add(p);
    }
    return result;
  }

  /// Dividir o time vencedor: os perdedores vão para o fim da fila e as vagas
  /// (2 times completos menos os vencedores) são preenchidas pela fila e,
  /// se faltar gente, pelos perdedores, na ordem em que eles foram para o fim.
  static List<Map<String, dynamic>> forSplit({
    required List<Map<String, dynamic>> presentPlayers,
    required List<Map<String, dynamic>> winners,
    required List<Map<String, dynamic>> losers,
    required int totalPlayers,
  }) {
    final loserIds = [for (final p in losers) playerIdFromObject(p)];
    final winnerIds = {for (final p in winners) playerIdFromObject(p)};
    final ordered = List<Map<String, dynamic>>.from(presentPlayers);
    for (final id in loserIds) {
      final i = ordered.indexWhere((e) => playerIdFromObject(e) == id);
      if (i != -1) ordered.add(ordered.removeAt(i));
    }
    final needed = 2 * totalPlayers - winners.length;
    return ordered
        .where((p) =>
            p['desistiu'] != true &&
            !winnerIds.contains(playerIdFromObject(p)))
        .take(needed < 0 ? 0 : needed)
        .toList();
  }
}
