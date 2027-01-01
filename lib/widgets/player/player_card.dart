import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../shared/player_image.dart';
import '../../utils/rating_calculator.dart';
import '../shared/app_card.dart';
import '../shared/player_avatar_frame.dart';
import '../shared/player_name_text.dart';
import '../shared/stars_badge.dart';

class PlayerCard extends StatelessWidget {
  final Map<String, dynamic> player;
  final VoidCallback onTap;
  final VoidCallback onRemove;

  const PlayerCard({
    super.key,
    required this.player,
    required this.onTap,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final String name = player['name'] ?? '';
    final String initial = name.isNotEmpty ? name[0].toUpperCase() : '?';
    final double rating = player['rating'] != null
        ? (player['rating'] as num).toDouble()
        : kRatingBase;
    final int games = player['totalGames'] ?? 0;
    final String? iconPath = player['icon'];
    final Color rColor = AppThemeTokens.ratingPillColor(rating);
    final frame = resolvePlayerFrame(player);

    return AppCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      onTap: onTap,
      child: Row(
        children: [
          PlayerAvatarFrame(
            frame: frame,
            compact: true,
            child: CircleAvatar(
              backgroundColor: tokens.surfaceAlt,
              radius: 26,
              child: iconPath != null
                  ? ClipOval(
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: PlayerImage(icon: iconPath, fit: BoxFit.contain),
                      ),
                    )
                  : Text(
                      initial,
                      style: TextStyle(
                        color: rColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 20,
                      ),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Flexible(
                      child: PlayerNameText(
                        name: name,
                        cosmetic: frame.cosmetic,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    if (frame.count > 0) ...[
                      const SizedBox(width: 6),
                      StarsBadge(stars: frame.count, size: 12),
                    ],
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(4),
                        child: LinearProgressIndicator(
                          value: rating / kMaxRating,
                          minHeight: 4,
                          backgroundColor: tokens.surfaceAlt,
                          valueColor: AlwaysStoppedAnimation<Color>(
                            rColor.withValues(alpha: 0.8),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Text(
                      getRatingLabel(rating, games),
                      style: TextStyle(
                        color: rColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: rColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(tokens.controlRadius),
              border: Border.all(
                color: rColor.withValues(alpha: 0.35),
                width: 1,
              ),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  rating.toStringAsFixed(1),
                  style: tokens.numberStyle(
                    color: rColor,
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '/10',
                  style: TextStyle(
                    color: rColor.withValues(alpha: 0.7),
                    fontSize: 9,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          GestureDetector(
            onTap: onRemove,
            child: Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: tokens.error.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(tokens.controlRadius),
              ),
              child: Icon(
                Icons.delete_outline_rounded,
                color: tokens.error,
                size: 17,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
