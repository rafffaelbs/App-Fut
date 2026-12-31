import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../shared/app_card.dart';

/// Seção "Sala de Troféus" com prêmios manuais e conquistas automáticas.
class PlayerBadgesSection extends StatelessWidget {
  final List<Map<String, dynamic>> autoBadges;
  final List<Map<String, dynamic>> manualBadges;
  final bool canAdminister;
  final VoidCallback onAddManualBadge;
  final void Function(int index, String? badgeId) onRemoveManualBadge;

  const PlayerBadgesSection({
    super.key,
    required this.autoBadges,
    required this.manualBadges,
    required this.canAdminister,
    required this.onAddManualBadge,
    required this.onRemoveManualBadge,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final List<Map<String, dynamic>> previewAuto = autoBadges.take(3).toList();
    final bool hasMoreBadges = autoBadges.length > 3;

    return AppCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(Icons.emoji_events, color: tokens.warning),
                  const SizedBox(width: 8),
                  Text(
                    'Sala de Troféus',
                    style: TextStyle(
                      fontFamily: tokens.bodyFontFamily,
                      color: tokens.textPrimary,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (hasMoreBadges)
                    TextButton(
                      onPressed: () => _showAllBadgesModal(context, autoBadges),
                      child: Text(
                        'Ver Todas',
                        style: TextStyle(
                          color: tokens.accentText,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (canAdminister)
                    IconButton(
                      icon: Icon(
                        Icons.add_circle_outline,
                        color: tokens.accentText,
                      ),
                      tooltip: 'Dar Prêmio Manual',
                      onPressed: onAddManualBadge,
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 12),
          if (previewAuto.isEmpty && manualBadges.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Nenhuma conquista ainda. Continue jogando!',
                  style: TextStyle(color: tokens.textMuted),
                ),
              ),
            )
          else ...[
            if (manualBadges.isNotEmpty) ...[
              Text(
                'Prêmios Especiais',
                style: TextStyle(
                  color: tokens.warning,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 100,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: manualBadges.length,
                  itemBuilder: (_, i) => SizedBox(
                    width: 85,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: PlayerBadgeCard(
                        badge: manualBadges[i],
                        isManual: true,
                        onLongPress: canAdminister
                            ? () => onRemoveManualBadge(
                                  i,
                                  manualBadges[i]['id']?.toString(),
                                )
                            : null,
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (previewAuto.isNotEmpty) ...[
              Text(
                'Conquistas Automáticas',
                style: TextStyle(
                  color: tokens.textMuted,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 90,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: previewAuto.length,
                  itemBuilder: (_, i) => SizedBox(
                    width: 85,
                    child: Padding(
                      padding: const EdgeInsets.only(right: 12),
                      child: PlayerBadgeCard(
                        badge: previewAuto[i],
                        isManual: false,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  void _showAllBadgesModal(
    BuildContext context,
    List<Map<String, dynamic>> allBadges,
  ) {
    final tokens = context.appTokens;
    showModalBottomSheet(
      context: context,
      backgroundColor: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius:
            BorderRadius.vertical(top: Radius.circular(tokens.cardRadius)),
      ),
      builder: (ctx) {
        final t = ctx.appTokens;
        return Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Todas as Conquistas',
                style: TextStyle(
                  fontFamily: t.bodyFontFamily,
                  color: t.textPrimary,
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              Expanded(
                child: GridView.builder(
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 3,
                    crossAxisSpacing: 12,
                    mainAxisSpacing: 12,
                    childAspectRatio: 0.8,
                  ),
                  itemCount: allBadges.length,
                  itemBuilder: (context, index) => PlayerBadgeCard(
                    badge: allBadges[index],
                    isManual: false,
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Card individual de conquista/insígnia (manual ou automática).
class PlayerBadgeCard extends StatelessWidget {
  final Map<String, dynamic> badge;
  final bool isManual;
  final VoidCallback? onLongPress;

  const PlayerBadgeCard({
    super.key,
    required this.badge,
    required this.isManual,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final Color badgeColor = isManual
        ? tokens.warning
        : (badge['color'] as Color? ?? tokens.accentText);
    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: badgeColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(tokens.controlRadius),
          border: Border.all(color: badgeColor.withValues(alpha: 0.35)),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              SizedBox(
                height: 35,
                width: 35,
                child: Image.asset(
                  badge['icon'],
                  errorBuilder: (_, _, _) => Icon(
                    isManual ? Icons.star : Icons.emoji_events,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                badge['title'],
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (!isManual)
                Text(
                  badge['desc'],
                  style: TextStyle(color: tokens.textMuted, fontSize: 10),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
