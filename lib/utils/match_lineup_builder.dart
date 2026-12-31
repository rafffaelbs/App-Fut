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
/// - Se [extraPlayers] (ex.: substituídos SH8) for informado, inclui quem
///   saiu trocado sem repetir `player_id`; se o mesmo jogador voltar a campo
///   ou mudar de time, prevalece uma única linha do último time em campo.
List<Map<String, dynamic>> buildMatchLineupMaps({
  required List<Map<String, dynamic>> redPlayers,
  required List<Map<String, dynamic>> whitePlayers,
  Map<String, dynamic>? gkRed,
  Map<String, dynamic>? gkWhite,
  List<({Map<String, dynamic> player, String team, bool isGoalkeeper})>
      extraPlayers = const [],
}) {
  final List<Map<String, dynamic>> lineupMaps = [];

  void addLineup(
    Map<String, dynamic> p,
    String team,
    bool isGk,
  ) {
    final pid = playerIdFromObject(p);
    if (pid.isEmpty) return;
    final existingIndex =
        lineupMaps.indexWhere((row) => row['player_id'] == pid);
    if (existingIndex != -1) {
      // Último time prevalece (sem duplicar o jogador).
      lineupMaps[existingIndex]['team'] = team;
      if (isGk) lineupMaps[existingIndex]['is_goalkeeper'] = true;
      return;
    }
    lineupMaps.add(
      MatchLineupModel(
        matchId: '',
        playerId: pid,
        team: team,
        isGoalkeeper: isGk,
      ).toMap(includeId: false)
        ..remove('match_id'),
    );
  }

  // Substituídos entram primeiro; quem terminou em campo sobrescreve o time.
  for (final extra in extraPlayers) {
    addLineup(extra.player, extra.team, extra.isGoalkeeper);
  }

  for (final p in redPlayers) {
    final pid = playerIdFromObject(p);
    addLineup(
      p,
      'red',
      gkRed != null && pid == playerIdFromObject(gkRed),
    );
  }
  for (final p in whitePlayers) {
    final pid = playerIdFromObject(p);
    addLineup(
      p,
      'white',
      gkWhite != null && pid == playerIdFromObject(gkWhite),
    );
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
