import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../shared/ranking_player_bits.dart';

/// Uma linha de ranking da tela de Estatísticas (jogador ou dupla).
/// [player]/[player2] seguem o formato de `GroupBootstrap.playerSnapshotMap`.
class StatRow {
  final Map<String, dynamic> player;
  final Map<String, dynamic>? player2;
  final String primary;
  final String? secondary;
  final Color? primaryColor;

  /// Valor usado para o empate de posições (1, 1, 3).
  final num tieValue;

  const StatRow({
    required this.player,
    required this.primary,
    required this.tieValue,
    this.player2,
    this.secondary,
    this.primaryColor,
  });

  String get searchName =>
      '${player['name'] ?? ''} ${player2?['name'] ?? ''}'.toLowerCase();
}

/// Linha de ranking: posição · [avatar] · nome(s) com cosméticos · valores.
class StatRowTile extends StatelessWidget {
  final StatRow row;
  final int position;
  final double height;
  final bool showAvatar;
  final VoidCallback? onTap;

  const StatRowTile({
    super.key,
    required this.row,
    required this.position,
    this.height = 40,
    this.showAvatar = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final nameStyle = TextStyle(
      fontFamily: tokens.bodyFontFamily,
      fontSize: 13,
      color: tokens.textPrimary,
    );
    final names = row.player2 == null
        ? RankName(player: row.player, style: nameStyle)
        : Row(
            children: [
              Flexible(
                  child: RankName(
                      player: row.player, style: nameStyle, showStars: false)),
              Text(' + ',
                  style: TextStyle(color: tokens.textMuted, fontSize: 13)),
              Flexible(
                  child: RankName(
                      player: row.player2!,
                      style: nameStyle,
                      showStars: false)),
            ],
          );
    return InkWell(
      onTap: onTap,
      child: SizedBox(
        height: height,
        child: Row(
          children: [
            SizedBox(
              width: 28,
              child: Text(
                '$position',
                style: tokens.numberStyle(
                  fontSize: 14,
                  color: position <= 3 ? tokens.textPrimary : tokens.textMuted,
                ),
              ),
            ),
            if (showAvatar) ...[
              RankAvatar(player: row.player, size: 32),
              const SizedBox(width: 10),
            ],
            Expanded(child: names),
            const SizedBox(width: 8),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  row.primary,
                  style: tokens.numberStyle(
                    fontSize: 16,
                    color: row.primaryColor ?? tokens.textPrimary,
                  ),
                ),
                if (row.secondary != null)
                  Text(
                    row.secondary!,
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.textMuted,
                      fontSize: 12,
                    ),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
