import 'dart:convert';

import 'package:flutter/material.dart';
import '../../domain/services/setup_outbox_info.dart'
    show describeSetupJob, formatSetupErrorMessage;
import 'package:flutter/services.dart';

import '../../app/app_services.dart';
import '../../services/partial_match_discard_helper.dart';
import '../../models/team_style.dart';
import '../../services/troca_store.dart';
import '../../theme/app_theme_tokens.dart';
import '../../widgets/shared/app_confirm_dialog.dart';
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
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return SimpleDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Editar Assistência",
          style: TextStyle(
            color: tokens.accentText,
            fontWeight: FontWeight.bold,
          ),
        ),
        children: [
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            child: Text(
              "Jogada Individual (Remover Assist.)",
              style: TextStyle(color: tokens.error, fontSize: 16),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onClearAssist();
            },
          ),
          Divider(color: tokens.border),
          ...teammates.map(
            (teammate) => SimpleDialogOption(
              padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
              child: PlayerNameText(
                name: teammate['name'].toString(),
                nameEffect: teammate['name_effect']?.toString(),
                style: TextStyle(
                  color: tokens.textPrimary,
                  fontSize: 16,
                ),
              ),
              onPressed: () {
                Navigator.pop(ctx);
                onSelectTeammate(teammate);
              },
            ),
          ),
          Divider(color: tokens.border),
          SimpleDialogOption(
            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 24),
            child: Row(
              children: [
                Icon(
                  Icons.sports_handball,
                  color: tokens.textPrimary,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  "Goleiro",
                  style: TextStyle(
                    color: tokens.textPrimary,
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
      );
    },
  );
}

void showMatchSummaryDialog({
  required BuildContext context,
  required int Function() getScoreRed,
  required int Function() getScoreWhite,
  required List<Map<String, dynamic>> matchEvents,
  List<TrocaRecord> substitutions = const [],
  required void Function(int eventIndex, StateSetter setDialogState) onEditAssist,
  required void Function(int eventIndex) onDeleteEvent,
  required VoidCallback onFinishMatch,
}) {
  int parseTimeSeconds(String? raw) {
    if (raw == null || raw.isEmpty) return 1 << 30;
    final m = RegExp(r'^(\d+):(\d{1,2})').firstMatch(raw);
    if (m == null) return 1 << 30;
    return int.parse(m.group(1)!) * 60 + int.parse(m.group(2)!);
  }

  showDialog(
    context: context,
    barrierDismissible: false,
    builder: (ctx) {
      return StatefulBuilder(
        builder: (context, setDialogState) {
          final tokens = context.appTokens;
          final items = <({
            int? eventIndex,
            TrocaRecord? sub,
            int sortSeconds,
            int order,
          })>[];
          int order = 0;
          for (int i = 0; i < matchEvents.length; i++) {
            items.add((
              eventIndex: i,
              sub: null,
              sortSeconds: parseTimeSeconds(matchEvents[i]['time']?.toString()),
              order: order++,
            ));
          }
          for (final sub in substitutions) {
            items.add((
              eventIndex: null,
              sub: sub,
              sortSeconds: sub.sortSeconds,
              order: order++,
            ));
          }
          items.sort((a, b) {
            final c = a.sortSeconds.compareTo(b.sortSeconds);
            return c != 0 ? c : a.order.compareTo(b.order);
          });

          return AlertDialog(
            backgroundColor: tokens.surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(tokens.cardRadius),
              side: BorderSide(color: tokens.border, width: tokens.borderWidth),
            ),
            title: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  "Súmula",
                  style: TextStyle(
                    color: tokens.textPrimary,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  "${getScoreRed()} x ${getScoreWhite()}",
                  style: tokens.numberStyle(
                    color: tokens.accentText,
                    fontWeight: FontWeight.bold,
                    fontSize: 20,
                  ),
                ),
              ],
            ),
            content: SizedBox(
              width: double.maxFinite,
              height: MediaQuery.of(context).size.height * 0.5,
              child: items.isEmpty
                  ? Center(
                      child: Text(
                        "Nenhum evento registrado.",
                        style: TextStyle(color: tokens.textMuted),
                      ),
                    )
                  : ListView.builder(
                      shrinkWrap: true,
                      itemCount: items.length,
                      itemBuilder: (c, idx) {
                        final item = items[idx];
                        if (item.sub != null) {
                          final sub = item.sub!;
                          final teamLabel =
                              sub.team == 'white' ? 'Branco' : 'Vermelho';
                          return ListTile(
                            contentPadding: EdgeInsets.zero,
                            dense: true,
                            leading: Icon(
                              Icons.swap_horiz,
                              color: tokens.accentText,
                              size: 20,
                            ),
                            title: Text(
                              "${sub.outName} → ${sub.inName}",
                              style: TextStyle(color: tokens.textPrimary),
                            ),
                            subtitle: Text(
                              "${sub.isGoalkeeper ? 'Troca de goleiro' : 'Substituição'} ($teamLabel)",
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 12,
                              ),
                            ),
                            trailing: sub.minute.isNotEmpty
                                ? Text(
                                    sub.minute,
                                    style: tokens.numberStyle(
                                      color: tokens.textMuted,
                                      fontSize: 12,
                                    ),
                                  )
                                : null,
                          );
                        }

                        final i = item.eventIndex!;
                        final ev = matchEvents[i];
                        IconData icon = Icons.circle;
                        Color iconColor = tokens.textMuted;
                        if (ev['type'] == 'goal') {
                          icon = Icons.sports_soccer;
                          iconColor = tokens.success;
                        } else if (ev['type'] == 'own_goal') {
                          icon = Icons.error_outline;
                          iconColor = tokens.error;
                        } else if (ev['type'] == 'yellow_card') {
                          icon = Icons.style;
                          iconColor = const Color(0xFFEAB308);
                        } else if (ev['type'] == 'red_card') {
                          icon = Icons.style;
                          iconColor = tokens.error;
                        }

                        return ListTile(
                          contentPadding: EdgeInsets.zero,
                          dense: true,
                          leading: Icon(icon, color: iconColor, size: 20),
                          title: Text(
                            "${ev['player']} (${ev['team']})",
                            style: TextStyle(color: tokens.textPrimary),
                          ),
                          subtitle: Text(
                            ev['type'] == 'goal'
                                ? (ev['assist'] != null
                                    ? "Assist: ${ev['assist']}"
                                    : "Individual")
                                : "",
                            style: TextStyle(
                              color: tokens.textMuted,
                              fontSize: 12,
                            ),
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (ev['type'] == 'goal')
                                IconButton(
                                  icon: Icon(
                                    Icons.edit,
                                    color: tokens.warning,
                                    size: 20,
                                  ),
                                  onPressed: () =>
                                      onEditAssist(i, setDialogState),
                                ),
                              IconButton(
                                icon: Icon(
                                  Icons.delete_outline,
                                  color: tokens.error,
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
                child: Text(
                  "Voltar ao Jogo",
                  style: TextStyle(color: tokens.textMuted),
                ),
              ),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: tokens.success,
                  foregroundColor: Colors.white,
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
    builder: (ctx) {
      final tokens = ctx.appTokens;
      final leftColor = leftStyle.color.computeLuminance() > 0.8 && !tokens.isDark
          ? tokens.textPrimary
          : leftStyle.accent;
      final rightColor = rightStyle.color.computeLuminance() > 0.8 && !tokens.isDark
          ? tokens.textPrimary
          : rightStyle.accent;
      return AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        title: Text(
          "Dividir qual time?",
          style: TextStyle(color: tokens.textPrimary),
        ),
        content: Text(
          "Empate: escolha o time que vai ser dividido.",
          style: TextStyle(color: tokens.textMuted),
        ),
        actions: [
          TextButton(
            child: Text(
              leftStyle.shortLabel,
              style: TextStyle(color: leftColor),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onChooseLeft();
            },
          ),
          TextButton(
            child: Text(
              rightStyle.shortLabel,
              style: TextStyle(color: rightColor),
            ),
            onPressed: () {
              Navigator.pop(ctx);
              onChooseRight();
            },
          ),
        ],
      );
    },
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
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            "Saindo de Campo",
            style: TextStyle(color: tokens.error),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: leavers.length,
              itemBuilder: (c, i) => ListTile(
                dense: true,
                leading: Icon(
                  Icons.arrow_downward,
                  color: tokens.error,
                ),
                title: Text(
                  leavers[i]['name'],
                  style: TextStyle(color: tokens.error, fontSize: 16),
                ),
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.surfaceAlt,
                foregroundColor: tokens.textPrimary,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                onShowEntering();
              },
              child: const Text("Ver Quem Entrou >>"),
            ),
          ],
        ),
      );
    },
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
    builder: (ctx) {
      final tokens = ctx.appTokens;
      return PopScope(
        canPop: false,
        child: AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            "Entrando em Campo",
            style: TextStyle(color: tokens.success),
          ),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: entering.length,
              itemBuilder: (c, i) => ListTile(
                dense: true,
                leading: Icon(
                  Icons.arrow_upward,
                  color: tokens.success,
                ),
                title: Text(
                  entering[i]['name'],
                  style: TextStyle(
                    color: tokens.success,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
          actions: [
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.success,
                foregroundColor: Colors.white,
              ),
              onPressed: () {
                Navigator.pop(ctx);
                onOk();
              },
              child: const Text("OK"),
            ),
          ],
        ),
      );
    },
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
      builder: (ctx, setDialogState) {
        final tokens = ctx.appTokens;
        return AlertDialog(
          backgroundColor: tokens.surface,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(tokens.cardRadius),
            side: BorderSide(color: tokens.border, width: tokens.borderWidth),
          ),
          title: Text(
            "Sincronização",
            style: TextStyle(color: tokens.textPrimary),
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
                          Text(
                            "Tudo sincronizado.",
                            style: TextStyle(color: tokens.textMuted),
                          )
                        else if (count > 0)
                          Text(
                            "$count item(ns) aguardando envio ao servidor "
                            "(peladas, jogadores ou partidas)."
                            "${err != null ? '\n\nÚltimo erro: $err' : ''}",
                            style: TextStyle(color: tokens.textMuted),
                          )
                        else
                          Text(
                            "Nada aguardando envio regular.",
                            style: TextStyle(color: tokens.textMuted),
                          ),
                        if (failedCount > 0) ...[
                          const SizedBox(height: 16),
                          Divider(color: tokens.border),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Icon(
                                Icons.warning_amber_rounded,
                                color: tokens.error,
                                size: 20,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                "Itens com problema",
                                style: TextStyle(
                                  color: tokens.textPrimary,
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
              child: Text("Tentar agora", style: TextStyle(color: tokens.accentText)),
            ),
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: Text("Fechar", style: TextStyle(color: tokens.textMuted)),
            ),
          ],
        );
      },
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

    final tokens = context.appTokens;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceAlt,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(color: tokens.border, width: tokens.borderWidth),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            scoreAndDate,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.w600,
              fontSize: 14,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            errorReason,
            style: TextStyle(
              color: tokens.error,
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
                  foregroundColor: tokens.textPrimary,
                  side: BorderSide(color: tokens.border),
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
                  foregroundColor: tokens.accentText,
                  side: BorderSide(color: tokens.border),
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
                  foregroundColor: tokens.error,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  visualDensity: VisualDensity.compact,
                ),
                icon: const Icon(Icons.delete_outline, size: 14),
                label: const Text("Descartar", style: TextStyle(fontSize: 12)),
                onPressed: () async {
                  final isMatchJob = job['match'] is Map &&
                      AppServices.instance.features.hasCloudDraftSync;
                  if (!isMatchJob) {
                    final confirmed = await showAppConfirmDialog(
                      context,
                      title: "Descartar item?",
                      message:
                          "Este item será removido deste aparelho e não será enviado ao servidor. "
                          "Você pode copiar os dados antes de descartar para não perder as informações.\n\n"
                          "Deseja realmente descartar este item?",
                      confirmLabel: "Descartar",
                      cancelLabel: "Cancelar",
                      destructive: true,
                    );
                    if (confirmed) {
                      await AppServices.instance.outbox.discardFailed(matchId);
                      if (context.mounted) onUpdated();
                    }
                    return;
                  }

                  final state = await PartialMatchDiscardHelper.inspectFailedJob(
                    job,
                    AppServices.instance.matches,
                  );
                  if (!context.mounted) return;

                  if (state == PartialMatchServerState.checkFailed) {
                    final localOnly = await showAppConfirmDialog(
                      context,
                      title: "Sem conexão com o servidor",
                      message:
                          "Não foi possível conferir se esta partida ficou pela metade no servidor.",
                      confirmLabel:
                          "Descartar só deste celular (pode sobrar um pedaço no servidor)",
                      cancelLabel: "Cancelar",
                      destructive: true,
                    );
                    if (localOnly) {
                      await PartialMatchDiscardHelper.discardFailedJob(
                        job: job,
                        matchesRepo: AppServices.instance.matches,
                        outbox: AppServices.instance.outbox,
                        forceLocalOnly: true,
                      );
                      if (context.mounted) onUpdated();
                    }
                    return;
                  }

                  final String message;
                  switch (state) {
                    case PartialMatchServerState.incomplete:
                      message =
                          "Esta partida ficou pela metade no servidor. Ao descartar, "
                          "ela será apagada do servidor e removida deste celular.";
                      break;
                    case PartialMatchServerState.complete:
                      message =
                          "Esta partida já está completa no servidor. Ao descartar, "
                          "ela será mantida no servidor e removida apenas da fila deste celular.";
                      break;
                    case PartialMatchServerState.notFound:
                    case PartialMatchServerState.checkFailed:
                      message =
                          "Esta partida não está no servidor. Ao descartar, "
                          "ela será removida apenas deste celular.";
                      break;
                  }

                  final confirmed = await showAppConfirmDialog(
                    context,
                    title: "Descartar partida?",
                    message: message,
                    confirmLabel: "Descartar",
                    cancelLabel: "Cancelar",
                    destructive: true,
                  );
                  if (!confirmed || !context.mounted) return;

                  try {
                    await PartialMatchDiscardHelper.discardFailedJob(
                      job: job,
                      matchesRepo: AppServices.instance.matches,
                      outbox: AppServices.instance.outbox,
                    );
                    if (context.mounted) onUpdated();
                  } catch (_) {
                    if (!context.mounted) return;
                    final localOnly = await showAppConfirmDialog(
                      context,
                      title: "Não foi possível apagar no servidor",
                      message:
                          "Sem internet ou sem permissão para apagar a partida parcial no servidor.",
                      confirmLabel:
                          "Descartar só deste celular (pode sobrar um pedaço no servidor)",
                      cancelLabel: "Cancelar",
                      destructive: true,
                    );
                    if (localOnly) {
                      await PartialMatchDiscardHelper.discardFailedJob(
                        job: job,
                        matchesRepo: AppServices.instance.matches,
                        outbox: AppServices.instance.outbox,
                        forceLocalOnly: true,
                      );
                      if (context.mounted) onUpdated();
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
