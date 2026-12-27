import 'package:flutter/material.dart';

import '../../constants/app_colors.dart';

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
    final List<Map<String, dynamic>> previewAuto = autoBadges.take(3).toList();
    final bool hasMoreBadges = autoBadges.length > 3;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.headerBlue,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Row(
                children: [
                  Icon(Icons.emoji_events, color: Colors.amber),
                  SizedBox(width: 8),
                  Text(
                    'Sala de Troféus',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  if (hasMoreBadges)
                    TextButton(
                      onPressed: () => _showAllBadgesModal(context, autoBadges),
                      child: const Text(
                        'Ver Todas',
                        style: TextStyle(
                          color: AppColors.accentBlue,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  if (canAdminister)
                    IconButton(
                      icon: const Icon(
                        Icons.add_circle_outline,
                        color: AppColors.accentBlue,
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
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 20),
              child: Center(
                child: Text(
                  'Nenhuma conquista ainda. Continue jogando!',
                  style: TextStyle(color: Colors.white38),
                ),
              ),
            )
          else ...[
            if (manualBadges.isNotEmpty) ...[
              const Text(
                'Prêmios Especiais',
                style: TextStyle(
                  color: Colors.amberAccent,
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
              const Text(
                'Conquistas Automáticas',
                style: TextStyle(
                  color: Colors.white54,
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
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.deepBlue,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Todas as Conquistas',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18,
                fontWeight: FontWeight.bold,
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
      ),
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
    final Color badgeColor = isManual
        ? Colors.amber
        : (badge['color'] as Color? ?? Colors.blueAccent);
    return GestureDetector(
      onLongPress: onLongPress,
      child: Container(
        decoration: BoxDecoration(
          color: badgeColor.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: badgeColor.withOpacity(0.3)),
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
                  errorBuilder: (_, __, ___) => Icon(
                    isManual ? Icons.star : Icons.emoji_events,
                    color: isManual ? Colors.amber : badgeColor,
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
                  style: const TextStyle(color: Colors.white54, fontSize: 10),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
