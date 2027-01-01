import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_services.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/constants.dart';
import '../../widgets/shared/app_sheet_drag_handle.dart';

void showMatchActionSheet({
  required BuildContext context,
  required bool isDraftMode,
  required VoidCallback onAddPlayers,
  required VoidCallback onSorteio,
  required VoidCallback onDraft,
  required VoidCallback onClearList,
}) {
  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    backgroundColor: parentTokens.surface,
    builder: (c) {
      final tokens = c.appTokens;
      return Wrap(
        children: [
          const AppSheetDragHandle(),
          ListTile(
            leading: Icon(Icons.person_add, color: tokens.success),
            title: Text(
              'Adicionar',
              style: TextStyle(color: tokens.textPrimary),
            ),
            onTap: () {
              Navigator.pop(c);
              onAddPlayers();
            },
          ),
          if (!isDraftMode)
            ListTile(
              leading: Icon(Icons.balance, color: tokens.warning),
              title: Text(
                'Sorteio Nivelado',
                style: TextStyle(color: tokens.textPrimary),
              ),
              onTap: () {
                Navigator.pop(c);
                onSorteio();
              },
            ),
          if (isDraftMode)
            ListTile(
              leading: Icon(
                Icons.sports_soccer,
                color: tokens.warning,
              ),
              title: Text(
                'Draft — Escolher Times',
                style: TextStyle(color: tokens.textPrimary),
              ),
              onTap: () {
                Navigator.pop(c);
                onDraft();
              },
            ),
          ListTile(
            leading: Icon(Icons.delete_forever, color: tokens.error),
            title: Text(
              'Limpar Tudo',
              style: TextStyle(color: tokens.textPrimary),
            ),
            onTap: () {
              Navigator.pop(c);
              onClearList();
            },
          ),
        ],
      );
    },
  );
}

void showConfirmEventDialog({
  required BuildContext context,
  required String type,
  required Map<String, dynamic> player,
  String? assist,
  required VoidCallback onConfirm,
}) {
  String actionText = "";
  if (type == 'goal') {
    actionText =
        "⚽ GOL: ${player['name']}\n${assist != null ? "🤝 ASSIST: $assist" : "🏃‍♂️ (Jogada Individual)"}";
  } else if (type == 'own_goal') {
    actionText = "❌ GOL CONTRA: ${player['name']}";
  } else if (type == 'yellow_card') {
    actionText = "🟨 CARTÃO AMARELO: ${player['name']}";
  } else if (type == 'red_card') {
    actionText = "🟥 CARTÃO VERMELHO: ${player['name']}";
  }

  showDialog(
    context: context,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Confirmar Evento?",
          style: TextStyle(color: tokens.textPrimary, fontWeight: FontWeight.bold),
        ),
        content: Text(
          actionText,
          style: TextStyle(color: tokens.textMuted, fontSize: 16),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(
              "Cancelar",
              style: TextStyle(color: tokens.error),
            ),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: tokens.accent,
              foregroundColor: tokens.onAccent,
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onConfirm();
            },
            child: const Text(
              "Lançar",
              style: TextStyle(
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    },
  );
}

void showInGameOptionsSheet({
  required BuildContext context,
  required Map<String, dynamic> player,
  required bool isGk,
  required bool isLinePlayer,
  required VoidCallback onGoal,
  required VoidCallback onOwnGoal,
  required VoidCallback onYellowCard,
  required VoidCallback onRedCard,
  required VoidCallback onSwapGoalkeeper,
  required VoidCallback onSubstitute,
  VoidCallback? onSwapWithOtherTeam,
  bool coringaEnabled = false,
  bool isCoringaPlayer = false,
  bool isCoringaPending = false,
  VoidCallback? onActivateCoringaAfterMatch,
  VoidCallback? onDeactivateCoringaBlocked,
  VoidCallback? onRemoveCoringaWithoutSub,
  VoidCallback? onSwapWithNextCoringa,
}) {
  Widget chip(
    AppThemeTokens tokens,
    IconData icon,
    Color color,
    String label,
    VoidCallback onTap, {
    required BuildContext ctx,
  }) {
    return ActionChip(
      backgroundColor: tokens.surfaceAlt,
      side: BorderSide(color: tokens.border),
      avatar: Icon(icon, color: color, size: 18),
      label: Text(
        label,
        style: TextStyle(color: tokens.textPrimary, fontSize: 12),
      ),
      onPressed: () {
        Navigator.pop(ctx);
        onTap();
      },
    );
  }

  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: parentTokens.surface,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      final managementChips = <Widget>[
        if (isGk)
          chip(tokens, Icons.swap_horiz_rounded, const Color(0xFFEA580C),
              'Trocar goleiro', onSwapGoalkeeper,
              ctx: ctx),
        if (isLinePlayer || isGk)
          chip(tokens, Icons.sync_alt, tokens.textMuted, 'Substituir',
              onSubstitute,
              ctx: ctx),
        if ((isLinePlayer || isGk) && onSwapWithOtherTeam != null)
          chip(tokens, Icons.swap_horiz, tokens.accentText,
              'Trocar com o outro time', onSwapWithOtherTeam,
              ctx: ctx),
        if (coringaEnabled && isLinePlayer && !isCoringaPlayer)
          chip(
            tokens,
            Icons.auto_awesome,
            isCoringaPending ? tokens.textMuted : const Color(0xFFD97706),
            isCoringaPending
                ? 'Coringa após o jogo'
                : 'Ativar coringa (após jogo)',
            () => onActivateCoringaAfterMatch?.call(),
            ctx: ctx,
          ),
        if (coringaEnabled && isLinePlayer && isCoringaPlayer) ...[
          if (onSwapWithNextCoringa != null)
            chip(
              tokens,
              Icons.swap_horiz,
              const Color(0xFFD97706),
              'Trocar coringa',
              onSwapWithNextCoringa,
              ctx: ctx,
            ),
          if (onRemoveCoringaWithoutSub != null)
            chip(
              tokens,
              Icons.person_remove_outlined,
              const Color(0xFFEA580C),
              'Tirar coringa',
              onRemoveCoringaWithoutSub,
              ctx: ctx,
            ),
          chip(
            tokens,
            Icons.block,
            tokens.textMuted,
            'Desativar coringa (bloqueado)',
            () => onDeactivateCoringaBlocked?.call(),
            ctx: ctx,
          ),
        ],
      ];

      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSheetDragHandle(),
              Text(
                "${player['name']}",
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: tokens.success,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(tokens.controlRadius),
                    ),
                  ),
                  icon: const Icon(Icons.sports_soccer, size: 20),
                  label: const Text(
                    'Gol',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                  ),
                  onPressed: () {
                    Navigator.pop(ctx);
                    onGoal();
                  },
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  chip(tokens, Icons.error_outline, tokens.error, 'Gol contra',
                      onOwnGoal,
                      ctx: ctx),
                  chip(tokens, Icons.style, const Color(0xFFEAB308), 'Amarelo',
                      onYellowCard,
                      ctx: ctx),
                  chip(tokens, Icons.style, tokens.error, 'Vermelho', onRedCard,
                      ctx: ctx),
                ],
              ),
              if (managementChips.isNotEmpty) ...[
                const SizedBox(height: 10),
                Divider(color: tokens.border, height: 1),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: managementChips,
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}

void showMatchSettingsSheet({
  required BuildContext context,
  required bool showTacticalPitch,
  required bool pitchHorizontal,
  required bool pitchUseChips,
  required bool requireGk,
  required bool confirmTimerEnabled,
  required bool queueBalanceEnabled,
  required Future<void> Function(bool value) onSetShowTacticalPitch,
  required void Function(bool value) onSetPitchHorizontal,
  required void Function(bool value) onSetPitchUseChips,
  required void Function(bool value) onSetRequireGk,
  required void Function(bool value) onSetConfirmTimerEnabled,
  required void Function(bool value) onSetQueueBalanceEnabled,
  bool coringaEnabled = false,
  int coringaMaxPerTeam = 1,
  Future<void> Function(bool enabled, int maxPerTeam)? onSetCoringaConfig,
}) {
  bool localShowTacticalPitch = showTacticalPitch;
  bool localPitchHorizontal = pitchHorizontal;
  bool localPitchUseChips = pitchUseChips;
  bool localRequireGk = requireGk;
  bool localConfirmTimerEnabled = confirmTimerEnabled;
  bool localQueueBalanceEnabled = queueBalanceEnabled;
  bool localCoringaEnabled = coringaEnabled;
  int localCoringaMax = coringaMaxPerTeam < 1 ? 1 : coringaMaxPerTeam;

  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: parentTokens.surface,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) {
        final tokens = context.appTokens;
        Widget sectionHeader(String title) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
            child: Text(
              title,
              style: TextStyle(
                color: tokens.accentText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
              ),
            ),
          );
        }

        return SafeArea(
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSheetDragHandle(),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Text(
                    "Configurações da Partida",
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                sectionHeader("Visual do campo"),
                SwitchListTile(
                  title: Text(
                    "Campo tático ou lista",
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    "Ligado: campo tático com cards. Desligado: lista de jogadores",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: localShowTacticalPitch,
                  onChanged: (val) async {
                    await onSetShowTacticalPitch(val);
                    setModalState(() => localShowTacticalPitch = val);
                  },
                ),
                SwitchListTile(
                  title: Text(
                    "Campo tático horizontal",
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    "Ligado: horizontal (padrão). Desligado: vertical",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: localPitchHorizontal,
                  onChanged: (val) async {
                    onSetPitchHorizontal(val);
                    setModalState(() => localPitchHorizontal = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('pitch_horizontal', val);
                  },
                ),
                SwitchListTile(
                  title: Text(
                    "Usar cards no campo tático",
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    AppServices.instance.features.useLocalizedCardLabels
                        ? "Desligado: chips com foto (padrão). Ligado: cards com estatísticas"
                        : "Desligado: chips com foto (padrão). Ligado: cards estilo FIFA",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: !localPitchUseChips,
                  onChanged: (val) async {
                    onSetPitchUseChips(!val);
                    setModalState(() => localPitchUseChips = !val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('pitch_use_cards', val);
                    await prefs.setBool('pitch_use_chips', !val);
                  },
                ),
                Divider(color: tokens.border),
                sectionHeader("Regras desta pelada"),
                SwitchListTile(
                  title: Text(
                    "Obrigatório ter goleiro para começar",
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    "Exige que ambos os times tenham goleiros definidos",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: localRequireGk,
                  onChanged: (val) async {
                    onSetRequireGk(val);
                    setModalState(() => localRequireGk = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool('require_gk', val);
                  },
                ),
                SwitchListTile(
                  title: Text(
                    "Timer de proteção ao confirmar",
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    "Bloqueia o botão Confirmar por 3s após encerrar para evitar cliques sem ler",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: localConfirmTimerEnabled,
                  onChanged: (val) async {
                    onSetConfirmTimerEnabled(val);
                    setModalState(() => localConfirmTimerEnabled = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(kPrefConfirmTimerEnabled, val);
                  },
                ),
                SwitchListTile(
                  title: Text(
                    "Fila equilibrada",
                    style: TextStyle(color: tokens.textPrimary),
                  ),
                  subtitle: Text(
                    "Pode deixar alguém da fila esperar 1 jogo a mais (entra garantido no seguinte) para os times ficarem mais parecidos. Desligado: fila na ordem pura",
                    style: TextStyle(color: tokens.textMuted, fontSize: 12),
                  ),
                  value: localQueueBalanceEnabled,
                  onChanged: (val) async {
                    onSetQueueBalanceEnabled(val);
                    setModalState(() => localQueueBalanceEnabled = val);
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setBool(kPrefQueueBalanceEnabled, val);
                  },
                ),
                if (onSetCoringaConfig != null) ...[
                  SwitchListTile(
                    title: Text(
                      "Fila de coringa",
                      style: TextStyle(color: tokens.textPrimary),
                    ),
                    subtitle: Text(
                      "Coringas entram como jogador a mais, com fila própria. Desativar vale a partir do fim da partida em andamento.",
                      style: TextStyle(color: tokens.textMuted, fontSize: 12),
                    ),
                    value: localCoringaEnabled,
                    onChanged: (val) async {
                      setModalState(() => localCoringaEnabled = val);
                      await onSetCoringaConfig(val, localCoringaMax);
                    },
                  ),
                  if (localCoringaEnabled)
                    Padding(
                      padding:
                          const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              "Máximo de coringas por time",
                              style: TextStyle(color: tokens.textMuted, fontSize: 13),
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.remove_circle_outline,
                                color: tokens.textMuted),
                            onPressed: localCoringaMax <= 1
                                ? null
                                : () async {
                                    final next = localCoringaMax - 1;
                                    setModalState(() => localCoringaMax = next);
                                    await onSetCoringaConfig(
                                      localCoringaEnabled,
                                      next,
                                    );
                                  },
                          ),
                          Text(
                            '$localCoringaMax',
                            style: const TextStyle(
                              color: Color(0xFFD97706),
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          IconButton(
                            icon: Icon(Icons.add_circle_outline,
                                color: tokens.textMuted),
                            onPressed: () async {
                              final next = localCoringaMax + 1;
                              setModalState(() => localCoringaMax = next);
                              await onSetCoringaConfig(localCoringaEnabled, next);
                            },
                          ),
                        ],
                      ),
                    ),
                ],
                const SizedBox(height: 20),
              ],
            ),
          ),
        );
      },
    ),
  );
}

/// Candidato elegível (ou bloqueado por limite de coringa) para troca direta
/// entre os dois times.
class SwapTeamCandidate {
  final Map<String, dynamic> player;
  final bool isGk;
  final bool isCoringa;
  final bool blockedByCoringaLimit;

  const SwapTeamCandidate({
    required this.player,
    this.isGk = false,
    this.isCoringa = false,
    this.blockedByCoringaLimit = false,
  });
}

/// Bottom sheet do Item 9: escolher quem do outro time troca de lugar com
/// [outgoing]. A fila de chegada não é alterada.
void showSwapTeamPlayerSheet({
  required BuildContext context,
  required Map<String, dynamic> outgoing,
  required String otherTeamLabel,
  required List<SwapTeamCandidate> candidates,
  required ValueChanged<SwapTeamCandidate> onSelectCandidate,
}) {
  final parentTokens = context.appTokens;
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: parentTokens.surface,
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return SafeArea(
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(ctx).size.height * 0.72,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const AppSheetDragHandle(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 2),
                child: Text(
                  'Trocar ${outgoing['name']} com $otherTeamLabel',
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
                child: Text(
                  'Toque em quem vem para o lugar dele. A fila de chegada não muda.',
                  style: TextStyle(color: tokens.textMuted, fontSize: 12),
                ),
              ),
              Divider(color: tokens.border, height: 1),
              if (candidates.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: Text(
                      'Nenhum jogador disponível no outro time.',
                      style: TextStyle(color: tokens.textMuted),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: candidates.length,
                    separatorBuilder: (_, _) =>
                        Divider(color: tokens.border, height: 1),
                    itemBuilder: (_, index) {
                      final candidate = candidates[index];
                      final tags = <String>[
                        if (candidate.isGk) 'Goleiro',
                        if (candidate.isCoringa) 'Coringa',
                        if (candidate.blockedByCoringaLimit)
                          'Limite de coringas',
                      ];
                      final enabled = !candidate.blockedByCoringaLimit;
                      return ListTile(
                        enabled: enabled,
                        leading: Icon(
                          candidate.isGk
                              ? Icons.sports_handball
                              : (candidate.isCoringa
                                  ? Icons.auto_awesome
                                  : Icons.person_outline),
                          color: !enabled
                              ? tokens.textMuted
                              : (candidate.isGk
                                  ? const Color(0xFFEA580C)
                                  : (candidate.isCoringa
                                      ? const Color(0xFFD97706)
                                      : tokens.accentText)),
                        ),
                        title: Text(
                          '${candidate.player['name']}',
                          style: TextStyle(
                            color: enabled
                                ? tokens.textPrimary
                                : tokens.textMuted,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        subtitle: tags.isEmpty
                            ? null
                            : Text(
                                tags.join(' · '),
                                style: TextStyle(
                                  color: candidate.blockedByCoringaLimit
                                      ? tokens.error
                                      : tokens.textMuted,
                                  fontSize: 12,
                                ),
                              ),
                        trailing: enabled
                            ? Icon(Icons.swap_horiz, color: tokens.accentText)
                            : Icon(Icons.block, color: tokens.textMuted),
                        onTap: !enabled
                            ? null
                            : () {
                                Navigator.pop(ctx);
                                onSelectCandidate(candidate);
                              },
                      );
                    },
                  ),
                ),
              const SizedBox(height: 8),
            ],
          ),
        ),
      );
    },
  );
}
