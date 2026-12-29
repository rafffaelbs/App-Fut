import 'dart:convert';

import 'package:flutter/material.dart';
import '../../domain/services/setup_outbox_info.dart'
    show describeSetupJob, formatSetupErrorMessage;
import 'package:flutter/services.dart';

import '../../app/app_services.dart';
import '../../constants/app_colors.dart';
import '../../models/team_style.dart';
import '../../widgets/shared/player_name_text.dart';

void showEditAssistDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> teammates,
  required VoidCallback onClearAssist,
  required void Function(Map<String, dynamic> teammate) onSelectTeammate,
  required VoidCallback onSelectGoalkeeper,
}) {
  showDialog(
    context: context,
    builder: (ctx) => SimpleDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Editar Assistência",
        style: TextStyle(
          color: AppColors.highlightBlue,
          fontWeight: FontWeight.bold,
        ),
      ),
      children: [
        SimpleDialogOption(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
          child: const Text(
            "Jogada Individual (Remover Assist.)",
            style: TextStyle(color: Colors.redAccent, fontSize: 16),
          ),
          onPressed: () {
            Navigator.pop(ctx);
            onClearAssist();
          },
        ),
        const Divider(color: Colors.white12),
        ...teammates.map(
          (teammate) => SimpleDialogOption(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            child: PlayerNameText(
              name: teammate['name'].toString(),
              nameEffect: teammate['name_effect']?.toString(),
              style: const TextStyle(
                color: AppColors.textWhite,
                fontSize: 16,
              ),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onSelectTeammate(teammate);
            },
          ),
        ),
        const Divider(color: Colors.white12),
        SimpleDialogOption(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
          child: const Row(
            children: [
              Icon(
                Icons.sports_handball,
                color: AppColors.textWhite,
                size: 20,
              ),
              SizedBox(width: 8),
              Text(
                "Goleiro",
                style: TextStyle(
                  color: AppColors.textWhite,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          onPressed: () {
            Navigator.pop(ctx);
            onSelectGoalkeeper();
          },
        ),
      ],
    ),
  );
}

void showMatchSummaryDialog({
  required BuildContext context,
  required int Function() getScoreRed,
  required int Function() getScoreWhite,
  required List<Map<String, dynamic>> matchEvents,
  required void Function(int eventIndex, StateSetter setDialogState) onEditAssist,
  required void Function(int eventIndex) onDeleteEvent,
  required VoidCallback onFinishMatch,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            backgroundColor: AppColors.deepBlue,
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  "Súmula",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "${getScoreRed()} x ${getScoreWhite()}",
                  style: const TextStyle(
                    color: AppColors.accentBlue,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: MediaQuery.of(context).size.height * 0.5,
              child: matchEvents.isEmpty
                  ? const Center(
                      child: Text(
                        "Nenhum evento registrado.",
                        style: TextStyle(color: Colors.white54),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: matchEvents.length,
                      itemBuilder: (c, i) {
                        final ev = matchEvents[i];
                        IconData icon = Icons.circle;
                        Color iconColor = Colors.grey;
                        if (ev['type'] == 'goal') {
                          icon = Icons.sports_soccer;
                          iconColor = Colors.greenAccent;
                        } else if (ev['type'] == 'own_goal') {
                          icon = Icons.error_outline;
                          iconColor = Colors.redAccent;
                        } else if (ev['type'] == 'yellow_card') {
                          icon = Icons.style;
                          iconColor = Colors.yellow;
                        } else if (ev['type'] == 'red_card') {
                          icon = Icons.style;
                          iconColor = Colors.red;
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(icon, color: iconColor, size: 20),
                          title: Text(
                            "${ev['player']} (${ev['team']})",
                            style: const TextStyle(color: Colors.white),
                          ),
                          subtitle: Text(
                            ev['type'] == 'goal'
                                ? (ev['assist'] != null
                                    ? "Assist: ${ev['assist']}"
                                    : "Individual")
                                : "",
                            style: const TextStyle(
                              color: Colors.white54,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (ev['type'] == 'goal')
                                IconButton(
                                  icon: const Icon(
                                    Icons.edit,
                                    color: Colors.amber,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      onEditAssist(i, setDialogState),
                                ),
                              IconButton(
                                icon: const Icon(
                                  Icons.delete_outline,
                                  color: Colors.redAccent,
                                  size: 20,
                                ),
                                onPressed: () {
                                  onDeleteEvent(i);
                                  setDialogState(() {});
                                },
                              ),
                            ],
                          ),
                        );
                      },
                    ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text(
                  "Voltar ao Jogo",
                  style: TextStyle(color: Colors.white54),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.green,
                ),
                onPressed: AppServices.instance.features.isReadOnly
                    ? null
                    : () {
                        Navigator.pop(ctx);
                        onFinishMatch();
                      },
                child: const Text(
                  "Encerrar Partida",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          );
        },
      );
    },
  );
}

void showChooseWinnerForSplitDialog({
  required BuildContext context,
  required TeamStyle leftStyle,
  required TeamStyle rightStyle,
  required VoidCallback onChooseLeft,
  required VoidCallback onChooseRight,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => AlertDialog(
      backgroundColor: AppColors.headerBlue,
      title: const Text(
        "Dividir qual time?",
        style: TextStyle(color: Colors.white),
      ),
      content: const Text(
        "Empate: escolha o time que vai ser dividido.",
        style: TextStyle(color: Colors.white70),
      ),
      actions: [
        TextButton(
          child: Text(
            leftStyle.shortLabel,
            style: TextStyle(color: leftStyle.accent),
          ),
          onPressed: () {
            Navigator.pop(ctx);
            onChooseLeft();
          },
        ),
        TextButton(
          child: Text(
            rightStyle.shortLabel,
            style: TextStyle(color: rightStyle.accent),
          ),
          onPressed: () {
            Navigator.pop(ctx);
            onChooseRight();
          },
        ),
      ],
    ),
  );
}

void showLeaversPopupDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> leavers,
  required VoidCallback onShowEntering,
}) {
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.deepBlue,
        title: const Text(
          "Saindo de Campo",
          style: TextStyle(color: Colors.redAccent),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: leavers.length,
            itemBuilder: (c, i) => ListTile(
              dense: true,
              leading: const Icon(
                Icons.arrow_downward,
                color: Colors.redAccent,
              ),
              title: Text(
                leavers[i]['name'],
                style: const TextStyle(color: Colors.redAccent, fontSize: 16),
              ),
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.white24),
            onPressed: () {
              Navigator.pop(ctx);
              onShowEntering();
            },
            child: const Text(
              "Ver Quem Entrou >>",
              style: TextStyle(color: Colors.white),
            ),
          ),
        ],
      ),
    ),
  );
}

void showEnteringPlayersPopupDialog({
  required BuildContext context,
  required List<Map<String, dynamic>> entering,
  required VoidCallback onOk,
}) {
  if (entering.isEmpty) return;
  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: AppColors.deepBlue,
        title: const Text(
          "Entrando em Campo",
          style: TextStyle(color: Colors.greenAccent),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: ListView.builder(
            shrinkWrap: true,
            itemCount: entering.length,
            itemBuilder: (c, i) => ListTile(
              dense: true,
              leading: const Icon(
                Icons.arrow_upward,
                color: Colors.greenAccent,
              ),
              title: Text(
                entering[i]['name'],
                style: const TextStyle(
                  color: Colors.greenAccent,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            onPressed: () {
              Navigator.pop(ctx);
              onOk();
            },
            child: const Text("OK", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ),
  );
}

void showPendingSyncDialog({
  required BuildContext context,
  required TeamStyle leftStyle,
  required TeamStyle rightStyle,
}) {
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setDialogState) => AlertDialog(
        backgroundColor: AppColors.headerBlue,
        title: const Text(
          "Sincronização",
          style: TextStyle(color: AppColors.textWhite),
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: SingleChildScrollView(
            child: ValueListenableBuilder<int>(
              valueListenable: AppServices.instance.outbox.pending,
              builder: (context, count, _) => ValueListenableBuilder<int>(
                valueListenable: AppServices.instance.outbox.failed,
                builder: (context, failedCount, _) =>
                    ValueListenableBuilder<String?>(
                  valueListenable: AppServices.instance.outbox.lastError,
                  builder: (context, err, _) => Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (count == 0 && failedCount == 0)
                        const Text(
                          "Tudo sincronizado.",
                          style: TextStyle(color: Colors.white70),
                        )
                      else if (count > 0)
                        Text(
                          "$count item(ns) aguardando envio ao servidor "
                          "(peladas, jogadores ou partidas)."
                          "${err != null ? '\n\nÚltimo erro: $err' : ''}",
                          style: const TextStyle(color: Colors.white70),
                        )
                      else
                        const Text(
                          "Nada aguardando envio regular.",
                          style: TextStyle(color: Colors.white70),
                        ),
                      if (failedCount > 0) ...[
                        const SizedBox(height: 16),
                        const Divider(color: AppColors.borderSubtle),
                        const SizedBox(height: 8),
                        const Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: AppColors.danger,
                              size: 20,
                            ),
                            SizedBox(width: 8),
                            Text(
                              "Itens com problema",
                              style: TextStyle(
                                color: AppColors.textWhite,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        FutureBuilder<List<Map<String, dynamic>>>(
                          future: AppServices.instance.outbox.failedJobs(),
                          builder: (context, snapshot) {
                            final failedList = snapshot.data ?? [];
                            if (failedList.isEmpty) {
                              return const SizedBox.shrink();
                            }
                            return Column(
                              children: [
                                for (final job in failedList)
                                  FailedMatchCard(
                                    job: job,
                                    leftStyle: leftStyle,
                                    rightStyle: rightStyle,
                                    onUpdated: () {
                                      if (ctx.mounted) {
                                        setDialogState(() {});
                                      }
                                    },
                                  ),
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => AppServices.instance.outbox.flush(),
            child: const Text("Tentar agora"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text("Fechar"),
          ),
        ],
      ),
    ),
  );
}

String formatFailedMatchScoreAndDate(
  Map<String, dynamic> job,
  TeamStyle leftStyle,
  TeamStyle rightStyle,
) {
  final match = job['match'] as Map<String, dynamic>? ?? {};
  final scoreRed = match['score_red'] ?? 0;
  final scoreWhite = match['score_white'] ?? 0;
  final playedAtStr = match['played_at']?.toString();
  String dateFormatted = '';
  if (playedAtStr != null) {
    final dt = DateTime.tryParse(playedAtStr)?.toLocal();
    if (dt != null) {
      final day = dt.day.toString().padLeft(2, '0');
      final month = dt.month.toString().padLeft(2, '0');
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      dateFormatted = '$day/$month às $hour:$minute - ';
    }
  }
  return '$dateFormatted${leftStyle.shortLabel} $scoreRed x $scoreWhite ${rightStyle.shortLabel}';
}

String formatOutboxErrorMessage(String? code, String? rawMsg) {
  switch (code) {
    case '23503':
      return 'Um jogador desta partida não existe mais no grupo';
    case '23502':
      return 'Dados obrigatórios da partida estão ausentes no servidor';
    case '23514':
      return 'Os dados da partida violam uma restrição do banco de dados';
    case '22P02':
      return 'Formato de identificador ou dado inválido';
    default:
      if (rawMsg != null && rawMsg.trim().isNotEmpty) {
        return rawMsg;
      }
      return 'Erro permanente ao processar a partida';
  }
}

class FailedMatchCard extends StatelessWidget {
  final Map<String, dynamic> job;
  final TeamStyle leftStyle;
  final TeamStyle rightStyle;
  final VoidCallback onUpdated;

  const FailedMatchCard({
    super.key,
    required this.job,
    required this.leftStyle,
    required this.rightStyle,
    required this.onUpdated,
  });

  @override
  Widget build(BuildContext context) {
    final isSetup = job['kind'] != null && job['op_id'] != null;
    final matchId =
        (isSetup ? job['op_id'] : job['match_id'])?.toString() ?? '';
    final scoreAndDate = isSetup
        ? describeSetupJob(job)
        : formatFailedMatchScoreAndDate(job, leftStyle, rightStyle);
    final errorReason = isSetup
        ? formatSetupErrorMessage(
            job['error_code']?.toString(),
            job['error_message']?.toString(),
            kind: job['kind']?.toString(),
          )
        : formatOutboxErrorMessage(
            job['error_code']?.toString(),
            job['error_message']?.toString(),
          );

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.surfaceSubtle,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.borderSubtle),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            scoreAndDate,
            style: const TextStyle(
              color: AppColors.textWhite,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            errorReason,
            style: const TextStyle(
              color: AppColors.danger,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 4,
            children: [
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.textPrimary,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.copy, size: 14),
                label:
                    const Text("Copiar dados", style: TextStyle(fontSize: 12)),
                onPressed: () async {
                  await Clipboard.setData(ClipboardData(text: jsonEncode(job)));
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text("Dados copiados com sucesso!"),
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                },
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.highlightBlue,
                  side: const BorderSide(color: AppColors.borderSubtle),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.refresh, size: 14),
                label:
                    const Text("Tentar de novo", style: TextStyle(fontSize: 12)),
                onPressed: () async {
                  await AppServices.instance.outbox.retryFailed(matchId);
                  if (context.mounted) {
                    onUpdated();
                  }
                },
              ),
              TextButton.icon(
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.danger,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.delete_outline, size: 14),
                label: const Text("Descartar", style: TextStyle(fontSize: 12)),
                onPressed: () async {
                  final confirmed = await showDialog<bool>(
                    context: context,
                    builder: (confirmCtx) => AlertDialog(
                      backgroundColor: AppColors.headerBlue,
                      title: const Text(
                        "Descartar item?",
                        style: TextStyle(color: AppColors.textWhite),
                      ),
                      content: const Text(
                        "Este item será removido deste aparelho e não será enviado ao servidor. "
                        "Você pode copiar os dados antes de descartar para não perder as informações.\n\n"
                        "Deseja realmente descartar este item?",
                        style: TextStyle(color: Colors.white70),
                      ),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.pop(confirmCtx, false),
                          child: const Text(
                            "Cancelar",
                            style: TextStyle(color: Colors.white54),
                          ),
                        ),
                        TextButton(
                          onPressed: () => Navigator.pop(confirmCtx, true),
                          child: const Text(
                            "Descartar",
                            style: TextStyle(color: AppColors.danger),
                          ),
                        ),
                      ],
                    ),
                  );
                  if (confirmed == true) {
                    await AppServices.instance.outbox.discardFailed(matchId);
                    if (context.mounted) {
                      onUpdated();
                    }
                  }
                },
              ),
            ],
          ),
        ],
      ),
    );
  }
}
