import 'package:flutter/material.dart';
import '../../theme/app_theme_tokens.dart';
import '../shared/player_image.dart';
import '../../utils/overall_calculator.dart';
import '../shared/app_card.dart';
import '../shared/player_name_text.dart';

class WaitlistCard extends StatelessWidget {
  final Map<String, dynamic> player;
  final int index;
  final int totalPlayers;
  final VoidCallback onTap;

  const WaitlistCard({
    super.key,
    required this.player,
    required this.index,
    required this.totalPlayers,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final bool isNextTeam = index < (totalPlayers * 2);
    final iconPath = player['icon'] as String?;
    final rating = playerOverallOf(player);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 8),
      padding: EdgeInsets.zero,
      borderColor: isNextTeam ? tokens.accent : tokens.border,
      borderWidth: isNextTeam ? 1.5 : tokens.borderWidth,
      child: Material(
        color: Colors.transparent,
        child: ListTile(
        leading: CircleAvatar(
          backgroundColor: isNextTeam
              ? tokens.accentSoft
              : tokens.surfaceAlt,
          child: iconPath != null && iconPath.isNotEmpty
              ? ClipOval(
                  child: PlayerImage(
                    icon: iconPath,
                    width: 40,
                    height: 40,
                    fit: BoxFit.cover,
                    fallback: Text(
                      "${index + 1}º",
                      style: TextStyle(
                        color: isNextTeam ? tokens.accentText : tokens.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                )
              : Text(
                  "${index + 1}º",
                  style: TextStyle(
                    color: isNextTeam ? tokens.accentText : tokens.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
        ),
        title: PlayerNameText(
          name: player['name'].toString(),
          nameEffect: player['name_effect']?.toString(),
          style: TextStyle(color: tokens.textPrimary, fontWeight: FontWeight.bold),
        ),
        subtitle: isNextTeam
            ? Text(
                "Próximo Time",
                style: TextStyle(
                  color: tokens.accentText,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              )
            : null,
        trailing: rating > 0
            ? Text(
                rating.round().toString(),
                style: TextStyle(
                  color: overallColor(rating),
                  fontWeight: FontWeight.bold,
                ),
              )
            : Icon(Icons.more_vert, color: tokens.textMuted),
        onTap: onTap,
        ),
      ),
    );
  }
}