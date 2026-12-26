import '../models/match_lineup_model.dart';
import 'constants.dart';
import 'player_identity.dart';

/// Monta as linhas de `match_lineups` para envio ao backend.
///
/// Regras (R1):
/// - Mantém exatamente os jogadores de linha de [redPlayers] (`'red'`) e
///   [whitePlayers] (`'white'`).
/// - Depois dos dois loops de linha, garante uma linha para [gkRed] (`'red'`) e
///   [gkWhite] (`'white'`) com `is_goalkeeper: true`.
/// - Se o goleiro já estiver em `lineupMaps` (por exemplo, também constava na
///   linha), apenas marca `is_goalkeeper: true` na linha existente, sem duplicar.
List<Map<String, dynamic>> buildMatchLineupMaps({
  required List<Map<String, dynamic>> redPlayers,
  required List<Map<String, dynamic>> whitePlayers,
  Map<String, dynamic>? gkRed,
  Map<String, dynamic>? gkWhite,
}) {
  final List<Map<String, dynamic>> lineupMaps = [];

  void addLineup(Map<String, dynamic> p, String team, Map<String, dynamic>? gk) {
    final pid = playerIdFromObject(p);
    if (pid.isEmpty) return;
    lineupMaps.add(
      MatchLineupModel(
        matchId: '',
        playerId: pid,
        team: team,
        isGoalkeeper: gk != null && pid == playerIdFromObject(gk),
      ).toMap(includeId: false)
        ..remove('match_id'),
    );
  }

  for (final p in redPlayers) {
    addLineup(p, 'red', gkRed);
  }
  for (final p in whitePlayers) {
    addLineup(p, 'white', gkWhite);
  }

  void ensureGoalkeeper(Map<String, dynamic>? gk, String team) {
    if (gk == null) return;
    final gkId = playerIdFromObject(gk);
    if (gkId.isEmpty) return;
    final existingIndex =
        lineupMaps.indexWhere((row) => row['player_id'] == gkId);
    if (existingIndex != -1) {
      lineupMaps[existingIndex]['is_goalkeeper'] = true;
      return;
    }
    lineupMaps.add(
      MatchLineupModel(
        matchId: '',
        playerId: gkId,
        team: team,
        isGoalkeeper: true,
      ).toMap(includeId: false)
        ..remove('match_id'),
    );
  }

  ensureGoalkeeper(gkRed, 'red');
  ensureGoalkeeper(gkWhite, 'white');

  return lineupMaps;
}

/// IDs não vazios dos goleiros atualmente ativos em campo.
Set<String> activeGoalkeeperIds({
  Map<String, dynamic>? activeGkRed,
  Map<String, dynamic>? activeGkWhite,
}) {
  final ids = <String>{};
  if (activeGkRed != null) {
    final id = playerIdFromObject(activeGkRed);
    if (id.isNotEmpty) ids.add(id);
  }
  if (activeGkWhite != null) {
    final id = playerIdFromObject(activeGkWhite);
    if (id.isNotEmpty) ids.add(id);
  }
  return ids;
}

/// Retorna `true` se [playerId] corresponde ao goleiro ativo vermelho ou branco.
bool isActiveGoalkeeperId(
  String playerId, {
  Map<String, dynamic>? activeGkRed,
  Map<String, dynamic>? activeGkWhite,
}) {
  if (playerId.isEmpty) return false;
  return activeGoalkeeperIds(
    activeGkRed: activeGkRed,
    activeGkWhite: activeGkWhite,
  ).contains(playerId);
}

/// Resolve os valores efetivos de `require_gk` e `queue_balance_enabled`
/// aplicando os padrões da Onda 1 (`kDefaultRequireGk` e
/// `kDefaultQueueBalanceEnabled`) quando a chave ainda não foi gravada.
({bool requireGk, bool queueBalanceEnabled}) resolveMatchToggleDefaults({
  required bool? requireGkPref,
  required bool? queueBalancePref,
}) {
  return (
    requireGk: requireGkPref ?? kDefaultRequireGk,
    queueBalanceEnabled: queueBalancePref ?? kDefaultQueueBalanceEnabled,
  );
}
