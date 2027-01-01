import '../domain/repositories/action_logs_repository.dart';
import '../models/action_log_entry.dart';

/// Formata entradas de `group_action_logs` em frases legíveis em português.
class ActionLogFormatter {
  const ActionLogFormatter._();

  /// Rótulos amigáveis para o filtro por tipo de ação.
  static const Map<String, String> actionLabels = {
    ActionLogsRepository.actionMatchCreate: 'Partida registrada',
    ActionLogsRepository.actionMatchUpdate: 'Partida editada',
    ActionLogsRepository.actionMatchDelete: 'Partida excluída',
    ActionLogsRepository.actionSessionCreate: 'Pelada criada',
    ActionLogsRepository.actionSessionUpdate: 'Pelada editada',
    ActionLogsRepository.actionSessionDelete: 'Pelada excluída',
    ActionLogsRepository.actionSeasonCreate: 'Temporada criada',
    ActionLogsRepository.actionSeasonUpdate: 'Temporada editada',
    ActionLogsRepository.actionSeasonDelete: 'Temporada excluída',
    ActionLogsRepository.actionPlayerCreate: 'Jogador criado',
    ActionLogsRepository.actionPlayerUpdate: 'Jogador editado',
    ActionLogsRepository.actionMemberRemove: 'Jogador removido',
    ActionLogsRepository.actionBadgeGrant: 'Prêmio concedido',
    ActionLogsRepository.actionBadgeRevoke: 'Prêmio removido',
    ActionLogsRepository.actionRoleChange: 'Papel alterado',
    ActionLogsRepository.actionJoinApprove: 'Entrada aprovada',
    ActionLogsRepository.actionJoinReject: 'Entrada recusada',
    ActionLogsRepository.actionShareLinkRotate: 'Link do site renovado',
    ActionLogsRepository.actionShareLinkRevoke: 'Link do site desativado',
    ActionLogsRepository.actionGroupUpdate: 'Grupo editado',
    ActionLogsRepository.actionSessionTakeover: 'Anotação assumida',
    ActionLogsRepository.actionConflictDecided: 'Conflito resolvido',
    ActionLogsRepository.actionGoalSoundSet: 'Som de gol definido',
    ActionLogsRepository.actionGoalSoundClear: 'Som de gol removido',
    ActionLogsRepository.actionNameEffectSet: 'Efeito de nome alterado',
    ActionLogsRepository.actionMonthlyHighlightSet: 'Craque do mês alterado',
    ActionLogsRepository.actionCommunityAttributesSet: 'Atributos alterados',
  };

  /// Resolve o nome de quem executou a ação.
  static String resolveActorName(
    ActionLogEntry entry, {
    Map<String, String> playerNamesById = const {},
    Map<String, String> memberNamesByUserId = const {},
  }) {
    if (entry.actorPlayerId != null && entry.actorPlayerId!.isNotEmpty) {
      final name = playerNamesById[entry.actorPlayerId!];
      if (name != null && name.trim().isNotEmpty) return name.trim();
    }
    if (entry.actorId.isNotEmpty) {
      final name = memberNamesByUserId[entry.actorId];
      if (name != null && name.trim().isNotEmpty) return name.trim();
    }
    return 'Admin';
  }

  /// Gera a frase principal para exibição na tela de Registro de ações.
  static String formatMessage(
    ActionLogEntry entry, {
    Map<String, String> playerNamesById = const {},
    Map<String, String> memberNamesByUserId = const {},
  }) {
    final actor = resolveActorName(
      entry,
      playerNamesById: playerNamesById,
      memberNamesByUserId: memberNamesByUserId,
    );
    final d = entry.details;
    final targetName = _resolveTargetName(entry, playerNamesById);
    final offlineSuffix = d['offline'] == true ? ' (sem internet)' : '';

    String base;
    switch (entry.action) {
      case ActionLogsRepository.actionMatchCreate:
        base = '$actor registrou a partida ${_matchSummary(d)}';
        break;
      case ActionLogsRepository.actionMatchUpdate:
        base = '$actor editou a partida ${_matchSummary(d)}';
        break;
      case ActionLogsRepository.actionMatchDelete:
        base = '$actor excluiu a partida ${_matchSummary(d)}';
        break;
      case ActionLogsRepository.actionSessionCreate:
        base = '$actor criou a pelada ${_sessionSummary(d)}';
        break;
      case ActionLogsRepository.actionSessionUpdate:
        base = '$actor editou a pelada ${_sessionSummary(d)}';
        break;
      case ActionLogsRepository.actionSessionDelete:
        base = '$actor excluiu a pelada ${_sessionSummary(d)}';
        break;
      case ActionLogsRepository.actionSeasonCreate:
        base = '$actor criou a temporada "${_str(d['name'], 'sem nome')}"';
        break;
      case ActionLogsRepository.actionSeasonUpdate:
        base = '$actor editou a temporada "${_str(d['name'], 'sem nome')}"';
        break;
      case ActionLogsRepository.actionSeasonDelete:
        base = '$actor excluiu a temporada "${_str(d['name'], 'sem nome')}"';
        break;
      case ActionLogsRepository.actionPlayerCreate:
        base = '$actor adicionou o jogador "${_str(d['name'], targetName)}"';
        break;
      case ActionLogsRepository.actionPlayerUpdate:
        final fields = _fieldsSummary(d['fields']);
        final name = _str(d['name'], targetName);
        base = fields.isEmpty
            ? '$actor editou o jogador "$name"'
            : '$actor editou o jogador "$name" ($fields)';
        break;
      case ActionLogsRepository.actionMemberRemove:
        base = '$actor removeu "${_str(d['name'], targetName)}" do grupo';
        break;
      case ActionLogsRepository.actionBadgeGrant:
        base =
            '$actor deu o prêmio "${_str(d['title'], 'prêmio')}" para $targetName';
        break;
      case ActionLogsRepository.actionBadgeRevoke:
        base =
            '$actor removeu o prêmio "${_str(d['title'], 'prêmio')}" de $targetName';
        break;
      case ActionLogsRepository.actionRoleChange:
        final role = d['role']?.toString() == 'admin' ? 'admin' : 'membro';
        base = '$actor mudou $targetName para $role';
        break;
      case ActionLogsRepository.actionJoinApprove:
        base =
            '$actor aprovou a entrada de "${_str(d['requested_name'], 'jogador')}"';
        break;
      case ActionLogsRepository.actionJoinReject:
        base =
            '$actor recusou a entrada de "${_str(d['requested_name'], 'jogador')}"';
        break;
      case ActionLogsRepository.actionShareLinkRotate:
        base = '$actor gerou um novo link do site';
        break;
      case ActionLogsRepository.actionShareLinkRevoke:
        base = '$actor desativou o link do site';
        break;
      case ActionLogsRepository.actionGroupUpdate:
        final fields = _fieldsSummary(d['fields']);
        base = fields.isEmpty
            ? '$actor editou o grupo'
            : '$actor editou o grupo ($fields)';
        break;
      case ActionLogsRepository.actionSessionTakeover:
        final prev = d['previous_editor']?.toString();
        base = (prev != null && prev.isNotEmpty)
            ? '$actor assumiu a anotação da pelada (antes com $prev)'
            : '$actor assumiu a anotação da pelada';
        break;
      case ActionLogsRepository.actionConflictDecided:
        final decision = _decisionLabel(d['decision']?.toString());
        base = '$actor resolveu um conflito de partida ($decision)';
        break;
      case ActionLogsRepository.actionGoalSoundSet:
        base = '$actor definiu o som de gol de $targetName';
        break;
      case ActionLogsRepository.actionGoalSoundClear:
        base = '$actor removeu o som de gol de $targetName';
        break;
      case ActionLogsRepository.actionNameEffectSet:
        base = '$actor alterou o efeito de nome de $targetName';
        break;
      case ActionLogsRepository.actionMonthlyHighlightSet:
        base = '$actor alterou o Craque do Mês ($targetName)';
        break;
      case ActionLogsRepository.actionCommunityAttributesSet:
        base = '$actor alterou os atributos de $targetName';
        break;
      default:
        base = '$actor: ${entry.action}';
    }

    return '$base$offlineSuffix';
  }

  /// Formata data e hora no padrão `dd/MM/yyyy HH:mm`.
  static String formatDateTime(DateTime dt) {
    final d = dt.day.toString().padLeft(2, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final y = dt.year.toString().padLeft(4, '0');
    final hh = dt.hour.toString().padLeft(2, '0');
    final mm = dt.minute.toString().padLeft(2, '0');
    return '$d/$m/$y $hh:$mm';
  }

  static String _resolveTargetName(
    ActionLogEntry entry,
    Map<String, String> playerNamesById,
  ) {
    if (entry.targetPlayerId != null && entry.targetPlayerId!.isNotEmpty) {
      final n = playerNamesById[entry.targetPlayerId!];
      if (n != null && n.trim().isNotEmpty) return n.trim();
    }
    final fromDetails = entry.details['name']?.toString();
    if (fromDetails != null && fromDetails.trim().isNotEmpty) {
      return fromDetails.trim();
    }
    return 'jogador';
  }

  static String _matchSummary(Map<String, dynamic> d) {
    final red = d['score_red'];
    final white = d['score_white'];
    final score = (red != null && white != null) ? '$red x $white' : '';
    final sessionTitle = d['session_title']?.toString().trim();
    if (score.isNotEmpty && sessionTitle != null && sessionTitle.isNotEmpty) {
      return '$score da pelada "$sessionTitle"';
    }
    if (score.isNotEmpty) return score;
    if (sessionTitle != null && sessionTitle.isNotEmpty) {
      return 'da pelada "$sessionTitle"';
    }
    return '';
  }

  static String _sessionSummary(Map<String, dynamic> d) {
    final title = d['title']?.toString().trim() ?? '';
    final date = d['date']?.toString().trim() ?? '';
    if (title.isNotEmpty && date.isNotEmpty) return '"$title" ($date)';
    if (title.isNotEmpty) return '"$title"';
    if (date.isNotEmpty) return '($date)';
    return '';
  }

  static String _fieldsSummary(dynamic raw) {
    if (raw is List) {
      return raw.map((e) => e.toString()).where((e) => e.isNotEmpty).join(', ');
    }
    if (raw is String) return raw.trim();
    return '';
  }

  static String _decisionLabel(String? decision) {
    switch (decision) {
      case 'keep_first':
        return 'ficou com a primeira';
      case 'keep_both':
        return 'manteve as duas';
      case 'replaced':
        return 'trocou pela nova';
      default:
        return decision ?? 'decidido';
    }
  }

  static String _str(dynamic value, String fallback) {
    final s = value?.toString().trim() ?? '';
    return s.isEmpty ? fallback : s;
  }
}
