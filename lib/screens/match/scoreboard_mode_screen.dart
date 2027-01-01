import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../../services/screen_wakelock_service.dart';
import '../../theme/app_theme_tokens.dart';

/// Instantâneo de leitura da partida usado pelo [ScoreboardModeScreen] para
/// permanecer 100% sincronizado com a `MatchScreen`.
class ScoreboardSnapshot {
  final int scoreRed;
  final int scoreWhite;
  final String timeString;
  final bool isRunning;
  final bool isOvertime;
  final bool isReadyToStart;
  final String leftLabel;
  final String rightLabel;
  final Color leftColor;
  final Color rightColor;
  final List<Map<String, dynamic>> redPlayers;
  final List<Map<String, dynamic>> whitePlayers;
  final List<Map<String, dynamic>> matchEvents;

  const ScoreboardSnapshot({
    required this.scoreRed,
    required this.scoreWhite,
    required this.timeString,
    required this.isRunning,
    required this.isOvertime,
    required this.isReadyToStart,
    required this.leftLabel,
    required this.rightLabel,
    required this.leftColor,
    required this.rightColor,
    required this.redPlayers,
    required this.whitePlayers,
    required this.matchEvents,
  });
}

/// Modo placar (Item 11): números gigantes e controles diretos para deixar o
/// celular na beira da quadra, em pé ou deitado.
///
/// Usa o mesmo estado/lances da `MatchScreen` e mantém a tela ligada
/// respeitando a preferência do Item 1.
class ScoreboardModeScreen extends StatefulWidget {
  final ValueListenable<int> revision;
  final ScoreboardSnapshot Function() readState;
  final VoidCallback onToggleTimer;
  final void Function(
    Map<String, dynamic> scorer,
    bool isRedTeam, {
    String? assist,
    String? assistId,
  }) onRegisterGoal;
  final void Function(Map<String, dynamic> player, bool isRedTeam)
      onRegisterOwnGoal;
  final bool Function() onUndoLastEvent;

  const ScoreboardModeScreen({
    super.key,
    required this.revision,
    required this.readState,
    required this.onToggleTimer,
    required this.onRegisterGoal,
    required this.onRegisterOwnGoal,
    required this.onUndoLastEvent,
  });

  @override
  State<ScoreboardModeScreen> createState() => _ScoreboardModeScreenState();
}

class _ScoreboardModeScreenState extends State<ScoreboardModeScreen> {
  @override
  void initState() {
    super.initState();
    ScreenWakelockService.instance.acquire();
  }

  @override
  void dispose() {
    ScreenWakelockService.instance.release();
    super.dispose();
  }

  String _pid(Map<String, dynamic> p) => (p['id'] ?? p['name'] ?? '').toString();

  Future<void> _openGoalFlow(
    BuildContext context,
    ScoreboardSnapshot snap, {
    required bool isRedTeam,
  }) async {
    final teamPlayers = isRedTeam ? snap.redPlayers : snap.whitePlayers;
    final teamLabel = isRedTeam ? snap.leftLabel : snap.rightLabel;
    final otherPlayers = isRedTeam ? snap.whitePlayers : snap.redPlayers;

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appTokens.surface,
      builder: (ctx) {
        final tokens = ctx.appTokens;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                  child: Text(
                    'Gol — $teamLabel',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    'Quem marcou?',
                    style: TextStyle(color: tokens.textMuted, fontSize: 14),
                  ),
                ),
                Divider(color: tokens.border, height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final p in teamPlayers)
                        ListTile(
                          leading: Icon(Icons.sports_soccer,
                              color: tokens.success),
                          title: Text(
                            '${p['name']}',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 17,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => Navigator.pop(ctx, {
                            'kind': 'goal',
                            'player': p,
                          }),
                        ),
                      if (otherPlayers.isNotEmpty) ...[
                        Divider(color: tokens.border, height: 1),
                        ListTile(
                          leading: Icon(Icons.error_outline,
                              color: tokens.error),
                          title: Text(
                            'Gol contra (do outro time)',
                            style: TextStyle(
                              color: tokens.error,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => Navigator.pop(ctx, {
                            'kind': 'own_goal',
                          }),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (result == null || !mounted) return;
    if (result['kind'] == 'own_goal') {
      if (!context.mounted) return;
      await _openOwnGoalFlow(
        context,
        snap,
        beneficiaryIsRed: isRedTeam,
      );
      return;
    }

    final scorer = result['player'] as Map<String, dynamic>;
    final scorerId = _pid(scorer);
    final teammates =
        teamPlayers.where((p) => _pid(p) != scorerId).toList();

    if (!context.mounted) return;
    final assistChoice = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appTokens.surface,
      builder: (ctx) {
        final tokens = ctx.appTokens;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.78,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                  child: Text(
                    'Assistência — ${scorer['name']}',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    'Quem deu o passe?',
                    style: TextStyle(color: tokens.textMuted, fontSize: 14),
                  ),
                ),
                Divider(color: tokens.border, height: 1),
                ListTile(
                  leading: Icon(Icons.directions_run, color: tokens.accentText),
                  title: Text(
                    'Sem assistência',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  onTap: () => Navigator.pop(ctx, {'none': true}),
                ),
                Divider(color: tokens.border, height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final mate in teammates)
                        ListTile(
                          leading: Icon(Icons.handshake_outlined,
                              color: tokens.textMuted),
                          title: Text(
                            '${mate['name']}',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 16,
                            ),
                          ),
                          onTap: () => Navigator.pop(ctx, {'player': mate}),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (assistChoice == null || !mounted) return;
    if (assistChoice['none'] == true) {
      widget.onRegisterGoal(scorer, isRedTeam, assist: null, assistId: null);
    } else {
      final mate = assistChoice['player'] as Map<String, dynamic>;
      widget.onRegisterGoal(
        scorer,
        isRedTeam,
        assist: mate['name']?.toString(),
        assistId: _pid(mate),
      );
    }
  }

  Future<void> _openOwnGoalFlow(
    BuildContext context,
    ScoreboardSnapshot snap, {
    required bool beneficiaryIsRed,
  }) async {
    // Quem marca o gol contra é jogador do time adversário ao que ganha o ponto.
    final offendingTeamIsRed = !beneficiaryIsRed;
    final candidates =
        offendingTeamIsRed ? snap.redPlayers : snap.whitePlayers;
    final offendingLabel =
        offendingTeamIsRed ? snap.leftLabel : snap.rightLabel;

    final picked = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.appTokens.surface,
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
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                  child: Text(
                    'Gol contra — $offendingLabel',
                    style: TextStyle(
                      color: tokens.error,
                      fontSize: 19,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Text(
                    'Qual jogador marcou contra?',
                    style: TextStyle(color: tokens.textMuted, fontSize: 14),
                  ),
                ),
                Divider(color: tokens.border, height: 1),
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final p in candidates)
                        ListTile(
                          leading:
                              Icon(Icons.error_outline, color: tokens.error),
                          title: Text(
                            '${p['name']}',
                            style: TextStyle(
                              color: tokens.textPrimary,
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () => Navigator.pop(ctx, p),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (picked == null || !mounted) return;
    widget.onRegisterOwnGoal(picked, offendingTeamIsRed);
  }

  String _formatLastEvent(ScoreboardSnapshot snap) {
    if (snap.matchEvents.isEmpty) return 'Nenhum lance ainda';
    final e = snap.matchEvents.last;
    final type = e['type']?.toString() ?? '';
    final player = e['player']?.toString() ?? '';
    final assist = e['assist']?.toString();
    final time = e['time']?.toString() ?? '';
    if (type == 'goal') {
      final assistPart =
          (assist != null && assist.isNotEmpty) ? ' ($assist)' : '';
      return 'GOL · $player$assistPart · $time';
    }
    if (type == 'own_goal') {
      return 'GOL CONTRA · $player · $time';
    }
    if (type == 'yellow_card') return 'AMARELO · $player · $time';
    if (type == 'red_card') return 'VERMELHO · $player · $time';
    return '$player · $time';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return ValueListenableBuilder<int>(
      valueListenable: widget.revision,
      builder: (context, _, _) {
        final snap = widget.readState();
        final timeColor = snap.isOvertime
            ? tokens.error
            : (snap.isRunning ? tokens.success : tokens.textMuted);

        return Scaffold(
          backgroundColor: tokens.bg,
          body: SafeArea(
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isLandscape =
                    constraints.maxWidth > constraints.maxHeight;
                final timerFontSize = isLandscape ? 42.0 : 40.0;
                final scoreFontSize = isLandscape
                    ? (constraints.maxHeight * 0.34).clamp(64.0, 140.0)
                    : (constraints.maxHeight * 0.17).clamp(56.0, 120.0);

                final topBar = Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  child: Row(
                    children: [
                      IconButton(
                        tooltip: 'Voltar para a partida',
                        icon: Icon(Icons.close, color: tokens.textPrimary),
                        onPressed: () => Navigator.pop(context),
                      ),
                      Expanded(
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Flexible(
                              child: FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(
                                  snap.isOvertime
                                      ? '${snap.timeString} +'
                                      : snap.timeString,
                                  style: tokens.numberStyle(
                                    fontSize: timerFontSize,
                                    color: timeColor,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            FilledButton.tonalIcon(
                              onPressed: (snap.isRunning || snap.isReadyToStart)
                                  ? widget.onToggleTimer
                                  : null,
                              style: FilledButton.styleFrom(
                                backgroundColor: snap.isRunning
                                    ? tokens.warning.withValues(alpha: 0.2)
                                    : tokens.success.withValues(alpha: 0.2),
                                foregroundColor: snap.isRunning
                                    ? tokens.warning
                                    : tokens.success,
                                minimumSize: const Size(48, 48),
                              ),
                              icon: Icon(
                                snap.isRunning
                                    ? Icons.pause_rounded
                                    : Icons.play_arrow_rounded,
                              ),
                              label: Text(
                                snap.isRunning ? 'Pausar' : 'Continuar',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold),
                              ),
                            ),
                          ],
                        ),
                      ),
                      TextButton.icon(
                        onPressed: snap.matchEvents.isEmpty
                            ? null
                            : () {
                                final undone = widget.onUndoLastEvent();
                                if (undone && mounted) {
                                  ScaffoldMessenger.of(context)
                                    ..hideCurrentSnackBar()
                                    ..showSnackBar(
                                      const SnackBar(
                                        content:
                                            Text('Último lance desfeito'),
                                        duration: Duration(seconds: 2),
                                      ),
                                    );
                                }
                              },
                        icon: const Icon(Icons.undo_rounded),
                        label: const Text('Desfazer'),
                      ),
                    ],
                  ),
                );

                final redPanel = _TeamScorePanel(
                  label: snap.leftLabel,
                  score: snap.scoreRed,
                  accentColor: snap.leftColor,
                  scoreFontSize: scoreFontSize,
                  goalButtonKey: const Key('scoreboard_goal_red'),
                  onGoalTap: () =>
                      _openGoalFlow(context, snap, isRedTeam: true),
                );

                final whitePanel = _TeamScorePanel(
                  label: snap.rightLabel,
                  score: snap.scoreWhite,
                  accentColor: snap.rightColor,
                  scoreFontSize: scoreFontSize,
                  goalButtonKey: const Key('scoreboard_goal_white'),
                  onGoalTap: () =>
                      _openGoalFlow(context, snap, isRedTeam: false),
                );

                final bodyContent = isLandscape
                    ? Row(
                        children: [
                          Expanded(child: redPanel),
                          const SizedBox(width: 12),
                          Expanded(child: whitePanel),
                        ],
                      )
                    : Column(
                        children: [
                          Expanded(child: redPanel),
                          const SizedBox(height: 12),
                          Expanded(child: whitePanel),
                        ],
                      );

                return Column(
                  children: [
                    topBar,
                    Expanded(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                        child: bodyContent,
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 2, 16, 10),
                      child: Text(
                        _formatLastEvent(snap),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.textMuted,
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        );
      },
    );
  }
}

class _TeamScorePanel extends StatelessWidget {
  final String label;
  final int score;
  final Color accentColor;
  final double scoreFontSize;
  final Key goalButtonKey;
  final VoidCallback onGoalTap;

  const _TeamScorePanel({
    required this.label,
    required this.score,
    required this.accentColor,
    required this.scoreFontSize,
    required this.goalButtonKey,
    required this.onGoalTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return Container(
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(tokens.cardRadius),
        border: Border.all(
          color: accentColor.withValues(alpha: 0.6),
          width: 2,
        ),
        boxShadow: tokens.cardShadow,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label.toUpperCase(),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 16,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
            ),
          ),
          Expanded(
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$score',
                  style: tokens.numberStyle(
                    fontSize: scoreFontSize,
                    fontWeight: FontWeight.w900,
                    color: tokens.textPrimary,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: ElevatedButton.icon(
              key: goalButtonKey,
              style: ElevatedButton.styleFrom(
                backgroundColor: tokens.success,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(tokens.controlRadius),
                ),
              ),
              icon: const Icon(Icons.sports_soccer, size: 24),
              label: Text(
                'GOL · $label',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              onPressed: onGoalTap,
            ),
          ),
        ],
      ),
    );
  }
}
