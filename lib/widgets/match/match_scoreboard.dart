import 'dart:async';

import 'package:flutter/material.dart';

import '../../models/team_style.dart';
import '../../theme/app_theme_tokens.dart';
import '../../services/team_style_manager.dart';
import '../shared/team_kit_icon.dart';

/// Header da partida estilo SofaScore: 72dp fixos, três colunas
/// (Time A · tempo + play/pause · Time B).
///
/// Os botões −/+ do placar ficam escondidos: toque longo no placar mostra
/// por alguns segundos (evita toque errado durante o jogo).
class MatchScoreboard extends StatefulWidget {
  static const double height = 72;

  final int scoreRed;
  final int scoreWhite;
  final double redTeamRating;
  final double whiteTeamRating;
  final String timeString;
  final bool isMatchRunning;
  final bool isOvertime;
  final bool isReadyToStart;

  final Function(bool isRed, int delta) onUpdateScore;
  final VoidCallback onStart;
  final VoidCallback onPause;
  final VoidCallback onStop;

  const MatchScoreboard({
    super.key,
    required this.scoreRed,
    required this.scoreWhite,
    required this.redTeamRating,
    required this.whiteTeamRating,
    required this.timeString,
    required this.isMatchRunning,
    required this.isOvertime,
    required this.isReadyToStart,
    required this.onUpdateScore,
    required this.onStart,
    required this.onPause,
    required this.onStop,
  });

  @override
  State<MatchScoreboard> createState() => _MatchScoreboardState();
}

class _MatchScoreboardState extends State<MatchScoreboard> {
  bool _showAdjust = false;
  Timer? _hideTimer;

  void _reveal() {
    _hideTimer?.cancel();
    setState(() => _showAdjust = true);
    _hideTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _showAdjust = false);
    });
  }

  @override
  void dispose() {
    _hideTimer?.cancel();
    super.dispose();
  }

  void _adjust(bool isRed, int delta) {
    widget.onUpdateScore(isRed, delta);
    _reveal(); // renova o tempo de exibição
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final mgr = TeamStyleManager.instance;
    final leftStyle = mgr.left;
    final rightStyle = mgr.right;
    return Container(
      height: MatchScoreboard.height,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: tokens.surface,
        border: Border(bottom: BorderSide(color: tokens.border, width: tokens.borderWidth)),
      ),
      child: Row(
        children: [
          Expanded(
            child: _team(
              tokens: tokens,
              name: leftStyle.shortLabel,
              style: leftStyle,
              rating: widget.redTeamRating,
              isRed: true,
            ),
          ),
          _score(tokens, widget.scoreRed, true),
          SizedBox(width: 108, child: _center(tokens)),
          _score(tokens, widget.scoreWhite, false),
          Expanded(
            child: _team(
              tokens: tokens,
              name: rightStyle.shortLabel,
              style: rightStyle,
              rating: widget.whiteTeamRating,
              isRed: false,
            ),
          ),
        ],
      ),
    );
  }

  Widget _team({
    required AppThemeTokens tokens,
    required String name,
    required TeamStyle style,
    required double rating,
    required bool isRed,
  }) {
    final logo = TeamKitIcon(style: style, size: 32);
    final info = Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment:
          isRed ? CrossAxisAlignment.start : CrossAxisAlignment.end,
      children: [
        Text(
          name,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: tokens.textPrimary,
            fontSize: 10,
            fontWeight: FontWeight.w600,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.star, color: tokens.warning, size: 12),
            const SizedBox(width: 2),
            Text(
              rating.toStringAsFixed(1),
              style: TextStyle(
                color: tokens.textMuted,
                fontSize: 11,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ],
    );
    final children = isRed
        ? [logo, const SizedBox(width: 6), Flexible(child: info)]
        : [Flexible(child: info), const SizedBox(width: 6), logo];
    return Row(
      mainAxisAlignment:
          isRed ? MainAxisAlignment.start : MainAxisAlignment.end,
      children: children,
    );
  }

  Widget _score(AppThemeTokens tokens, int value, bool isRed) {
    final number = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onLongPress: _reveal,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 6),
        child: Text(
          '$value',
          style: tokens.numberStyle(
            fontSize: 40,
            fontWeight: FontWeight.w700,
            color: tokens.textPrimary,
          ),
        ),
      ),
    );
    if (!_showAdjust) return number;
    final minus = _adjustBtn(tokens, Icons.remove, () => _adjust(isRed, -1));
    final plus = _adjustBtn(tokens, Icons.add, () => _adjust(isRed, 1));
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [minus, number, plus],
    );
  }

  Widget _adjustBtn(AppThemeTokens tokens, IconData icon, VoidCallback onTap) {
    return SizedBox(
      width: 28,
      height: 28,
      child: IconButton(
        padding: EdgeInsets.zero,
        iconSize: 18,
        color: tokens.accentText,
        icon: Icon(icon),
        onPressed: onTap,
      ),
    );
  }

  Widget _center(AppThemeTokens tokens) {
    final timeColor = widget.isOvertime
        ? tokens.error
        : (widget.isMatchRunning ? tokens.success : tokens.textMuted);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text(
          widget.isOvertime ? '${widget.timeString} +' : widget.timeString,
          style: tokens.numberStyle(fontSize: 20, color: timeColor),
        ),
        const SizedBox(height: 2),
        if (!widget.isMatchRunning)
          _circle(
            tokens,
            tokens.success,
            Icons.play_arrow,
            widget.isReadyToStart ? widget.onStart : null,
          )
        else
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _circle(tokens, tokens.warning, Icons.pause, widget.onPause),
              const SizedBox(width: 12),
              _circle(tokens, tokens.error, Icons.stop, widget.onStop),
            ],
          ),
      ],
    );
  }

  Widget _circle(
    AppThemeTokens tokens,
    Color color,
    IconData icon,
    VoidCallback? onPressed,
  ) {
    final enabled = onPressed != null;
    return Material(
      color: enabled ? color : tokens.surfaceAlt,
      shape: const CircleBorder(),
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: onPressed,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Icon(
            icon,
            size: 22,
            color: enabled ? Colors.white : tokens.textMuted,
          ),
        ),
      ),
    );
  }
}
