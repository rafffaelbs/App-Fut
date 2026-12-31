import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../app/app_services.dart';
import '../../constants/app_colors.dart';
import '../../utils/constants.dart';

void showMatchActionSheet({
  required BuildContext context,
  required bool isDraftMode,
  required VoidCallback onAddPlayers,
  required VoidCallback onSorteio,
  required VoidCallback onDraft,
  required VoidCallback onClearList,
}) {
  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.headerBlue,
    builder: (c) => Wrap(
      children: [
        ListTile(
          leading: const Icon(Icons.person_add, color: Colors.greenAccent),
          title: const Text(
            'Adicionar',
            style: TextStyle(color: AppColors.textWhite),
          ),
          onTap: () {
            Navigator.pop(c);
            onAddPlayers();
          },
        ),
        if (!isDraftMode)
          ListTile(
            leading: const Icon(Icons.balance, color: Colors.orangeAccent),
            title: const Text(
              'Sorteio Nivelado',
              style: TextStyle(color: AppColors.textWhite),
            ),
            onTap: () {
              Navigator.pop(c);
              onSorteio();
            },
          ),
        if (isDraftMode)
          ListTile(
            leading: const Icon(
              Icons.sports_soccer,
              color: Colors.orangeAccent,
            ),
            title: const Text(
              'Draft — Escolher Times',
              style: TextStyle(color: AppColors.textWhite),
            ),
            onTap: () {
              Navigator.pop(c);
              onDraft();
            },
          ),
        ListTile(
          leading: const Icon(Icons.delete_forever, color: Colors.redAccent),
          title: const Text(
            'Limpar Tudo',
            style: TextStyle(color: AppColors.textWhite),
          ),
          onTap: () {
            Navigator.pop(c);
            onClearList();
          },
        ),
      ],
    ),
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
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Confirmar Evento?",
        style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
      ),
      content: Text(
        actionText,
        style: const TextStyle(color: Colors.white70, fontSize: 16),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: const Text(
            "Cancelar",
            style: TextStyle(color: Colors.redAccent),
          ),
        ),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.accentBlue,
          ),
          onPressed: () {
            Navigator.pop(ctx);
            onConfirm();
          },
          child: const Text(
            "Lançar",
            style: TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ],
    ),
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
  bool coringaEnabled = false,
  bool isCoringaPlayer = false,
  bool isCoringaPending = false,
  VoidCallback? onActivateCoringaAfterMatch,
  VoidCallback? onDeactivateCoringaBlocked,
  VoidCallback? onRemoveCoringaWithoutSub,
  VoidCallback? onSwapWithNextCoringa,
}) {
  Widget chip(
    IconData icon,
    Color color,
    String label,
    VoidCallback onTap, {
    required BuildContext ctx,
  }) {
    return ActionChip(
      backgroundColor: AppColors.surfaceSubtle,
      side: const BorderSide(color: AppColors.borderSubtle),
      avatar: Icon(icon, color: color, size: 18),
      label: Text(
        label,
        style: const TextStyle(color: AppColors.textPrimary, fontSize: 12),
      ),
      onPressed: () {
        Navigator.pop(ctx);
        onTap();
      },
    );
  }

  showModalBottomSheet(
    context: context,
    backgroundColor: AppColors.surfaceElevated,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 12),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "${player['name']}",
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                chip(Icons.sports_soccer, AppColors.success, 'Gol', onGoal,
                    ctx: ctx),
                chip(Icons.error_outline, AppColors.danger, 'Gol contra',
                    onOwnGoal,
                    ctx: ctx),
                chip(Icons.style, AppColors.yellowWarning, 'Amarelo',
                    onYellowCard,
                    ctx: ctx),
                chip(Icons.style, AppColors.danger, 'Vermelho', onRedCard,
                    ctx: ctx),
                if (isGk)
                  chip(Icons.swap_horiz_rounded, AppColors.orangeStreak,
                      'Trocar goleiro', onSwapGoalkeeper,
                      ctx: ctx),
                if (isLinePlayer || isGk)
                  chip(Icons.sync_alt, AppColors.textMuted, 'Substituir',
                      onSubstitute,
                      ctx: ctx),
                if (coringaEnabled && isLinePlayer && !isCoringaPlayer)
                  chip(
                    Icons.auto_awesome,
                    isCoringaPending
                        ? AppColors.textMuted
                        : AppColors.goldAccent,
                    isCoringaPending
                        ? 'Coringa após o jogo'
                        : 'Ativar coringa (após jogo)',
                    () => onActivateCoringaAfterMatch?.call(),
                    ctx: ctx,
                  ),
                if (coringaEnabled && isLinePlayer && isCoringaPlayer) ...[
                  if (onSwapWithNextCoringa != null)
                    chip(
                      Icons.swap_horiz,
                      AppColors.goldAccent,
                      'Trocar coringa',
                      onSwapWithNextCoringa,
                      ctx: ctx,
                    ),
                  if (onRemoveCoringaWithoutSub != null)
                    chip(
                      Icons.person_remove_outlined,
                      AppColors.orangeStreak,
                      'Tirar coringa',
                      onRemoveCoringaWithoutSub,
                      ctx: ctx,
                    ),
                  chip(
                    Icons.block,
                    AppColors.textMuted,
                    'Desativar coringa (bloqueado)',
                    () => onDeactivateCoringaBlocked?.call(),
                    ctx: ctx,
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    ),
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

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: AppColors.deepBlue,
    builder: (ctx) => StatefulBuilder(
      builder: (context, setModalState) => SafeArea(
        child: SingleChildScrollView(
          child: Wrap(
        children: [
          const Padding(
            padding: EdgeInsets.all(16.0),
            child: Text(
              "Configurações da Partida",
              style: TextStyle(
                color: Colors.white54,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          SwitchListTile(
            activeColor: AppColors.accentBlue,
            title: const Text(
              "Campo tático ou lista",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Ligado: campo tático com cards. Desligado: lista de jogadores",
              style: TextStyle(color: Colors.white54, fontSize: 12),
            ),
            value: localShowTacticalPitch,
            onChanged: (val) async {
              await onSetShowTacticalPitch(val);
              setModalState(() => localShowTacticalPitch = val);
            },
          ),
          SwitchListTile(
            activeColor: AppColors.accentBlue,
            title: const Text(
              "Campo tático horizontal",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Ligado: horizontal (padrão). Desligado: vertical",
              style: TextStyle(color: Colors.white54, fontSize: 12),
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
            activeColor: AppColors.accentBlue,
            title: const Text(
              "Usar cards no campo tático",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: Text(
              AppServices.instance.features.useLocalizedCardLabels
                  ? "Desligado: chips com foto (padrão). Ligado: cards com estatísticas"
                  : "Desligado: chips com foto (padrão). Ligado: cards estilo FIFA",
              style: const TextStyle(color: Colors.white54, fontSize: 12),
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
          SwitchListTile(
            activeColor: AppColors.accentBlue,
            title: const Text(
              "Obrigatório ter goleiro para começar",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Exige que ambos os times tenham goleiros definidos",
              style: TextStyle(color: Colors.white54, fontSize: 12),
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
            activeColor: AppColors.accentBlue,
            title: const Text(
              "Timer de proteção ao confirmar",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Bloqueia o botão Confirmar por 3s após encerrar para evitar cliques sem ler",
              style: TextStyle(color: Colors.white54, fontSize: 12),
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
            activeColor: AppColors.accentBlue,
            title: const Text(
              "Fila equilibrada",
              style: TextStyle(color: Colors.white),
            ),
            subtitle: const Text(
              "Pode deixar alguém da fila esperar 1 jogo a mais (entra garantido no seguinte) para os times ficarem mais parecidos. Desligado: fila na ordem pura",
              style: TextStyle(color: Colors.white54, fontSize: 12),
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
            const Divider(color: Colors.white12),
            SwitchListTile(
              activeColor: AppColors.goldAccent,
              title: const Text(
                "Fila de coringa",
                style: TextStyle(color: Colors.white),
              ),
              subtitle: const Text(
                "Coringas entram como jogador a mais, com fila própria. Desativar vale a partir do fim da partida em andamento.",
                style: TextStyle(color: Colors.white54, fontSize: 12),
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
                    const Expanded(
                      child: Text(
                        "Máximo de coringas por time",
                        style: TextStyle(color: Colors.white70, fontSize: 13),
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.remove_circle_outline,
                          color: Colors.white70),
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
                        color: AppColors.goldAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.add_circle_outline,
                          color: Colors.white70),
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
      ),
    ),
  );
}
