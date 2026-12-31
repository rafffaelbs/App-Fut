import 'dart:async';
import 'package:flutter/material.dart';
import '../../theme/app_theme_tokens.dart';
import '../../utils/constants.dart';
import '../../utils/player_identity.dart';
import '../shared/app_sheet_drag_handle.dart';

enum MatchExitType {
  removeWhite,
  removeRed,
  removeBoth,
  splitWinner,
}

/// Ação de saída e reorganização de times após o término de uma partida.
class MatchExitAction {
  final MatchExitType type;
  final String title;
  final String badgeText;
  final String description;
  final String leavingSummary;
  final String stayingSummary;
  final List<Map<String, dynamic>> leavers;
  final List<Map<String, dynamic>> entering;
  final List<Map<String, dynamic>>? splitWinners;
  final List<Map<String, dynamic>>? splitLosers;

  /// Linha extra "Equilíbrio:" (ex.: "diferença de força ≈ 0.8 pt ..."). Opcional.
  final String? balanceNote;

  /// Linha extra "Fila:" quando a fila foi ajustada para equilibrar. Opcional.
  final String? queueNote;

  /// Coringas que entram ou continuam no time esquerdo (Vermelho).
  final List<Map<String, dynamic>> coringasToRed;

  /// Coringas que entram ou continuam no time direito (Branco).
  final List<Map<String, dynamic>> coringasToWhite;

  /// Coringas que entram/continuam quando o lado ainda não pode ser conhecido
  /// ("misturar" ou dividir após empate).
  final List<Map<String, dynamic>> coringasNoSide;

  /// Verdadeiro quando a própria ação não define o lado antes da confirmação
  /// (ex.: dividir um dos times após empate).
  final bool coringaSideUnknown;

  final String leftTeamLabel;
  final String rightTeamLabel;

  const MatchExitAction({
    required this.type,
    required this.title,
    required this.badgeText,
    required this.description,
    required this.leavingSummary,
    required this.stayingSummary,
    required this.leavers,
    required this.entering,
    this.splitWinners,
    this.splitLosers,
    this.balanceNote,
    this.queueNote,
    this.coringasToRed = const [],
    this.coringasToWhite = const [],
    this.coringasNoSide = const [],
    this.coringaSideUnknown = false,
    this.leftTeamLabel = 'Vermelho',
    this.rightTeamLabel = 'Branco',
  });
}

/// Diálogo com confirmação explícita do que acontecerá ao encerrar a partida,
/// botões com peso visual equivalente e timer de proteção configurável.
class MatchFinishConfirmationDialog extends StatefulWidget {
  final int scoreRed;
  final int scoreWhite;
  final String resultTitle;
  final Color resultColor;
  final MatchExitAction defaultAction;
  final List<MatchExitAction> manualOptions;
  final bool timerEnabled;
  final int timerDurationSeconds;
  final ValueChanged<MatchExitAction> onConfirm;

  /// Se informado, o diálogo mostra a opção "Equilibrar os times em campo" e chama este callback (em vez de [onConfirm]) com a escolha.
  final void Function(MatchExitAction action, bool mixAll)? onConfirmMix;

  /// Se verdadeiro, exibe a opção "Coringas descansam na próxima" (SH11 item 14).
  final bool showCoringasRestOption;

  /// Callback completo com `(action, mixAll, restCoringas)`. Se informado, tem
  /// precedência sobre [onConfirmMix] e [onConfirm].
  final void Function(MatchExitAction action, bool mixAll, bool restCoringas)?
      onConfirmFull;

  const MatchFinishConfirmationDialog({
    super.key,
    required this.scoreRed,
    required this.scoreWhite,
    required this.resultTitle,
    required this.resultColor,
    required this.defaultAction,
    required this.manualOptions,
    this.timerEnabled = true,
    this.timerDurationSeconds = kMatchFinishConfirmationDelaySeconds,
    required this.onConfirm,
    this.onConfirmMix,
    this.showCoringasRestOption = false,
    this.onConfirmFull,
  });

  @override
  State<MatchFinishConfirmationDialog> createState() =>
      _MatchFinishConfirmationDialogState();
}

class _MatchFinishConfirmationDialogState
    extends State<MatchFinishConfirmationDialog> {
  late MatchExitAction _currentAction;
  bool _mixAll = false;
  bool _restCoringas = false;
  int _remainingSeconds = 0;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _currentAction = widget.defaultAction;
    _startTimer();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _startTimer() {
    _timer?.cancel();
    if (!widget.timerEnabled || widget.timerDurationSeconds <= 0) {
      _remainingSeconds = 0;
      return;
    }

    setState(() {
      _remainingSeconds = widget.timerDurationSeconds;
    });

    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!mounted) return;
      setState(() {
        if (_remainingSeconds > 1) {
          _remainingSeconds--;
        } else {
          _remainingSeconds = 0;
          timer.cancel();
        }
      });
    });
  }

  void _setAction(MatchExitAction action) {
    setState(() {
      _currentAction = action;
    });
    // Reinicia o timer sempre que a ação muda para garantir leitura
    _startTimer();
  }

  void _openManualSelection() {
    final parentTokens = context.appTokens;
    showModalBottomSheet(
      context: context,
      backgroundColor: parentTokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(parentTokens.cardRadius > 0 ? 16 : 0),
        ),
      ),
      builder: (bCtx) {
        final tokens = bCtx.appTokens;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const AppSheetDragHandle(),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  child: Text(
                    'Escolha quem sai de campo:',
                    style: TextStyle(
                      color: tokens.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                Divider(color: tokens.border),
                ...widget.manualOptions.map((opt) {
                  final isSelected = opt.type == _currentAction.type;
                  return ListTile(
                    leading: Icon(
                      isSelected
                          ? Icons.radio_button_checked
                          : Icons.radio_button_off,
                      color: isSelected
                          ? tokens.accent
                          : tokens.textMuted,
                    ),
                    title: Text(
                      opt.title,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontWeight:
                            isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                    subtitle: Text(
                      opt.description,
                      style: TextStyle(
                          color: tokens.textMuted, fontSize: 12),
                    ),
                    onTap: () {
                      Navigator.pop(bCtx);
                      _setAction(opt);
                    },
                  );
                }),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final isConfirmDisabled = widget.timerEnabled && _remainingSeconds > 0;

    return PopScope(
      canPop: false,
      child: AlertDialog(
        backgroundColor: tokens.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(tokens.cardRadius),
          side: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
        titlePadding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
        contentPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        title: Column(
          children: [
            Text(
              widget.resultTitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: widget.resultColor,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Placar Final: ${widget.scoreRed} x ${widget.scoreWhite}',
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 16,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const SizedBox(height: 8),
              // Card destacado com a ação explícita
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: tokens.surfaceAlt,
                  borderRadius: BorderRadius.circular(tokens.cardRadius),
                  border: Border.all(
                    color: tokens.accent.withValues(alpha: 0.7),
                    width: 1.5,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: tokens.accentSoft,
                            borderRadius: BorderRadius.circular(tokens.chipRadius),
                            border: Border.all(
                              color: tokens.accent.withValues(alpha: 0.4),
                            ),
                          ),
                          child: Text(
                            _currentAction.badgeText.toUpperCase(),
                            style: TextStyle(
                              color: tokens.accentText,
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 0.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _currentAction.title,
                      style: TextStyle(
                        color: tokens.textPrimary,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _currentAction.description,
                      style: TextStyle(
                        color: tokens.textMuted,
                        fontSize: 13,
                      ),
                    ),
                    Divider(color: tokens.border, height: 20),
                    _buildDetailRow(
                      tokens: tokens,
                      icon: Icons.logout,
                      iconColor: tokens.error,
                      label: 'Sai:',
                      value: _currentAction.leavingSummary,
                    ),
                    const SizedBox(height: 6),
                    _buildDetailRow(
                      tokens: tokens,
                      icon: Icons.check_circle_outline,
                      iconColor: tokens.success,
                      label: 'Fica:',
                      value: _currentAction.stayingSummary,
                    ),
                    const SizedBox(height: 6),
                    _buildDetailRow(
                      tokens: tokens,
                      icon: Icons.login,
                      iconColor: tokens.accentText,
                      label: 'Entra:',
                      value: _formatEnteringPlayers(
                        _currentAction,
                        mixAll: _mixAll,
                        restCoringas: _restCoringas,
                      ),
                    ),
                    if (_currentAction.queueNote != null) ...[
                      const SizedBox(height: 6),
                      _buildDetailRow(
                        tokens: tokens,
                        icon: Icons.swap_vert,
                        iconColor: tokens.warning,
                        label: 'Fila:',
                        value: _currentAction.queueNote!,
                      ),
                    ],
                    if (_currentAction.balanceNote != null) ...[
                      const SizedBox(height: 6),
                      _buildDetailRow(
                        tokens: tokens,
                        icon: Icons.balance,
                        iconColor: tokens.success,
                        label: 'Equilíbrio:',
                        value: _currentAction.balanceNote!,
                      ),
                    ],
                  ],
                ),
              ),
              if (widget.onConfirmMix != null &&
                  _currentAction.type != MatchExitType.splitWinner)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: tokens.accent,
                  value: _mixAll,
                  onChanged: (v) => setState(() => _mixAll = v ?? false),
                  title: Text(
                    'Equilibrar os times em campo',
                    style: TextStyle(color: tokens.textPrimary, fontSize: 13),
                  ),
                  subtitle: Text(
                    'Refaz os dois times, equilibrados, depois de montar a próxima partida.',
                    style: TextStyle(color: tokens.textMuted, fontSize: 11),
                  ),
                ),
              if (widget.showCoringasRestOption)
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: const Color(0xFFD97706),
                  value: _restCoringas,
                  onChanged: (v) =>
                      setState(() => _restCoringas = v ?? false),
                  title: Text(
                    'Coringas descansam na próxima',
                    style: TextStyle(color: tokens.textPrimary, fontSize: 13),
                  ),
                  subtitle: Text(
                    'Mantém a posição deles na fila de coringas sem desativar o estado.',
                    style: TextStyle(color: tokens.textMuted, fontSize: 11),
                  ),
                ),
            ],
          ),
        ),
        actions: [
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  // Botão 1: "Alterar na Mão" com mesmo peso visual
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: tokens.textPrimary,
                        side: BorderSide(color: tokens.border),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(tokens.controlRadius),
                        ),
                      ),
                      onPressed: _openManualSelection,
                      icon: const Icon(Icons.tune, size: 18),
                      label: const Text(
                        'Alterar na Mão',
                        style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  // Botão 2: "Confirmar" com timer de proteção
                  Expanded(
                    child: Semantics(
                      enabled: !isConfirmDisabled,
                      label: isConfirmDisabled
                          ? 'Confirmar ação, aguarde $_remainingSeconds segundos'
                          : 'Confirmar ação',
                      child: ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: isConfirmDisabled
                              ? tokens.surfaceAlt
                              : tokens.accent,
                          foregroundColor: isConfirmDisabled
                              ? tokens.textMuted
                              : tokens.onAccent,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          elevation: isConfirmDisabled ? 0 : 2,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(tokens.controlRadius),
                          ),
                        ),
                        onPressed: isConfirmDisabled
                            ? null
                            : () {
                                Navigator.pop(context);
                                if (widget.onConfirmFull != null) {
                                  widget.onConfirmFull!(
                                    _currentAction,
                                    _mixAll,
                                    _restCoringas,
                                  );
                                } else if (widget.onConfirmMix != null) {
                                  widget.onConfirmMix!(_currentAction, _mixAll);
                                } else {
                                  widget.onConfirm(_currentAction);
                                }
                              },
                        icon: Icon(
                          isConfirmDisabled ? Icons.hourglass_top : Icons.check,
                          size: 18,
                        ),
                        label: Text(
                          isConfirmDisabled
                              ? 'Confirmar ($_remainingSeconds)'
                              : 'Confirmar',
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              SizedBox(
                width: double.infinity,
                child: TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: Text(
                    'Cancelar',
                    style: TextStyle(
                      color: tokens.textMuted,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDetailRow({
    required AppThemeTokens tokens,
    required IconData icon,
    required Color iconColor,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: iconColor, size: 16),
        const SizedBox(width: 6),
        Text(
          '$label ',
          style: TextStyle(
            color: tokens.textMuted,
            fontSize: 12,
            fontWeight: FontWeight.bold,
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              color: tokens.textPrimary,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  String _formatEnteringPlayers(
    MatchExitAction action, {
    required bool mixAll,
    required bool restCoringas,
  }) {
    String nameOf(Map<String, dynamic> p) =>
        (p['name'] ?? playerIdFromObject(p)).toString();

    final normalText = action.entering.map(nameOf).join(', ');
    String coringaText = '';

    if (!restCoringas) {
      final sideUnknown = mixAll || action.coringaSideUnknown;
      if (sideUnknown) {
        final list = action.coringasNoSide.isNotEmpty
            ? action.coringasNoSide
            : [...action.coringasToRed, ...action.coringasToWhite];
        if (list.isNotEmpty) {
          coringaText = 'Coringas: ${list.map(nameOf).join(', ')}';
        }
      } else if (action.coringasToRed.isNotEmpty ||
          action.coringasToWhite.isNotEmpty) {
        final parts = <String>[];
        if (action.coringasToRed.isNotEmpty) {
          parts.add(
            '${action.leftTeamLabel}: ${action.coringasToRed.map(nameOf).join(', ')}',
          );
        }
        if (action.coringasToWhite.isNotEmpty) {
          parts.add(
            '${action.rightTeamLabel}: ${action.coringasToWhite.map(nameOf).join(', ')}',
          );
        }
        coringaText = 'Coringas: ${parts.join(' · ')}';
      }
    }

    if (normalText.isEmpty && coringaText.isEmpty) {
      return 'Nenhum jogador na fila';
    }
    if (normalText.isEmpty) return coringaText;
    if (coringaText.isEmpty) return normalText;
    return '$normalText\n$coringaText';
  }
}
