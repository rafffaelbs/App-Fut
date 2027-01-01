import 'package:flutter/material.dart';
import '../../theme/app_theme_tokens.dart';
import '../shared/player_image.dart';
import '../../services/team_style_manager.dart';
import '../../utils/overall_calculator.dart';
import '../shared/player_name_text.dart';

class PlayerFieldSlot extends StatelessWidget {
  final Map<String, dynamic>? player;
  final bool isRed;
  final VoidCallback onTap;

  const PlayerFieldSlot({
    super.key,
    required this.player,
    required this.isRed,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final hasPlayer = player != null;
    final teamColor = TeamStyleManager.instance.bySide(isLeft: isRed).color;
    final iconPath = hasPlayer ? player!['icon'] as String? : null;
    final rating = hasPlayer ? playerOverallOf(player!) : 0.0;
    final isLightTeam = teamColor.computeLuminance() > 0.8;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: hasPlayer
              ? (isRed
                    ? tokens.surfaceAlt.withValues(alpha: 0.92)
                    : tokens.surface.withValues(alpha: 0.92))
              : Colors.transparent,
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          border: Border.all(
            color: hasPlayer
                ? (isLightTeam
                    ? tokens.whiteTeamBorder
                    : teamColor.withValues(alpha: isRed ? 0.5 : 0.35))
                : tokens.border.withValues(alpha: 0.5),
            width: tokens.borderWidth,
            style: hasPlayer ? BorderStyle.solid : BorderStyle.none,
          ),
        ),
        child: Row(
          children: [
            // --- PLAYER ICON / AVATAR ---
            CircleAvatar(
              radius: 18,
              backgroundColor: hasPlayer
                  ? teamColor.withValues(alpha: isRed ? 0.25 : 0.15)
                  : tokens.surfaceAlt.withValues(alpha: 0.5),
              child: !hasPlayer
                  ? Icon(Icons.add, color: tokens.textMuted)
                  : (iconPath != null && iconPath.isNotEmpty
                        ? ClipOval(
                            child: PlayerImage(
                              icon: iconPath,
                              width: 36,
                              height: 36,
                              fit: BoxFit.cover,
                              fallback: Icon(
                                Icons.person,
                                color: isLightTeam
                                    ? tokens.textPrimary
                                    : (isRed ? teamColor : tokens.textPrimary),
                              ),
                            ),
                          )
                        : Icon(
                            Icons.person,
                            color: isLightTeam
                                ? tokens.textPrimary
                                : (isRed ? teamColor : tokens.textPrimary),
                          )),
            ),
            const SizedBox(width: 8),

            // --- NAME AND RATING ---
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  PlayerNameText(
                    name: hasPlayer ? player!['name'].toString() : "Vazio",
                    player: player,
                    style: TextStyle(
                      color: hasPlayer ? tokens.textPrimary : tokens.textMuted,
                      fontWeight: hasPlayer
                          ? FontWeight.bold
                          : FontWeight.normal,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  if (hasPlayer && rating > 0)
                    Text(
                      "OVR: ${rating.round()}",
                      style: TextStyle(
                        color: overallColor(rating),
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
