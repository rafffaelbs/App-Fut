import 'dart:math';

import 'package:flutter/material.dart';

import '../../theme/app_theme_tokens.dart';
import '../shared/player_image.dart';
import '../shared/app_card.dart';
import '../shared/app_state_views.dart';
import '../shared/player_avatar_frame.dart';
import '../shared/player_name_text.dart';
import 'arrival_swipe.dart';
import 'overall_badge.dart';

class OrderArrivalTab extends StatelessWidget {
  final List<Map<String, dynamic>> presentPlayers;
  final int totalPlayersPerTeam;
  final String Function(Map<String, dynamic>) pidOf;
  final void Function(List<Map<String, dynamic>> reordered) onReorder;
  final void Function(Map<String, dynamic> player) onSwipeAbsent;
  final void Function(Map<String, dynamic> player) onSwipeArrived;
  final void Function(Map<String, dynamic> player) onTapPlayer;

  const OrderArrivalTab({
    super.key,
    required this.presentPlayers,
    required this.totalPlayersPerTeam,
    required this.pidOf,
    required this.onReorder,
    required this.onSwipeAbsent,
    required this.onSwipeArrived,
    required this.onTapPlayer,
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    if (presentPlayers.isEmpty) {
      return const AppEmptyState(
        icon: Icons.people_outline,
        title: "Lista vazia.",
      );
    }
    final activePlayers =
        presentPlayers.where((p) => p['desistiu'] != true).toList();
    final desistPlayers =
        presentPlayers.where((p) => p['desistiu'] == true).toList();
    final displayList = [...activePlayers, ...desistPlayers];
    int total = activePlayers.length;
    int times = total ~/ totalPlayersPerTeam;
    int sobram = total % totalPlayersPerTeam;
    // "8/12 chegaram": meta = próximo múltiplo do tamanho do time (mín. 2 times).
    final int meta = max(
      totalPlayersPerTeam * 2,
      ((total + totalPlayersPerTeam - 1) ~/ totalPlayersPerTeam) *
          totalPlayersPerTeam,
    );
    String resumoText = "$total/$meta chegaram | $times Times";
    if (sobram > 0) resumoText += " | Restam $sobram";

    return ReorderableListView(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 84),
      header: AppCard(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
        color: tokens.surfaceAlt,
        boxShadow: const [],
        child: Center(
          child: Text(
            resumoText,
            style: TextStyle(
              color: tokens.textPrimary,
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),
      ),
      onReorder: (oldIndex, newIndex) {
        if (newIndex > oldIndex) newIndex -= 1;
        // Jogadores que desistiram ficam fixos na seção final;
        // arrastar não se aplica a eles.
        if (oldIndex >= activePlayers.length) return;
        if (newIndex >= activePlayers.length) {
          newIndex = activePlayers.length - 1;
        }
        final updatedActive = [...activePlayers];
        final item = updatedActive.removeAt(oldIndex);
        updatedActive.insert(newIndex, item);
        onReorder([...updatedActive, ...desistPlayers]);
      },
      children: [
        for (int i = 0, activeCount = 0; i < displayList.length; i++)
          Builder(
            key: ValueKey(pidOf(displayList[i])),
            builder: (context) {
              final bool desistiu = displayList[i]['desistiu'] == true;
              final bool isFirstDesistente =
                  desistiu && i == activePlayers.length;
              if (!desistiu) activeCount++;
              final int displayOrder = activeCount;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (isFirstDesistente)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 8, top: 4),
                      child: Row(
                        children: [
                          Expanded(child: Divider(color: tokens.border)),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            child: Text(
                              "DESISTIRAM (${desistPlayers.length})",
                              style: TextStyle(
                                color: tokens.textMuted,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ),
                          Expanded(child: Divider(color: tokens.border)),
                        ],
                      ),
                    ),
                  ArrivalSwipe(
                    playerId: pidOf(displayList[i]),
                    absent: desistiu,
                    onAbsent: () => onSwipeAbsent(displayList[i]),
                    onArrived: () => onSwipeArrived(displayList[i]),
                    child: AppCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: EdgeInsets.zero,
                      child: Material(
                        color: Colors.transparent,
                        child: ListTile(
                          leading: Stack(
                            clipBehavior: Clip.none,
                            alignment: Alignment.bottomRight,
                            children: [
                              PlayerAvatarFrame(
                                frame: resolvePlayerFrame(displayList[i]),
                                compact: true,
                                isCircular: true,
                                child: CircleAvatar(
                                  backgroundColor: tokens.surfaceAlt,
                                  child: displayList[i]['icon'] != null &&
                                          displayList[i]['icon']
                                              .toString()
                                              .isNotEmpty
                                      ? ClipOval(
                                          child: PlayerImage(
                                            icon: displayList[i]['icon']
                                                .toString(),
                                            width: 40,
                                            height: 40,
                                            fit: BoxFit.cover,
                                            fallback: Text(
                                              displayList[i]['name'][0]
                                                  .toUpperCase(),
                                              style: TextStyle(
                                                color: tokens.textPrimary,
                                                fontWeight: FontWeight.bold,
                                              ),
                                            ),
                                          ),
                                        )
                                      : Text(
                                          displayList[i]['name'][0]
                                              .toUpperCase(),
                                          style: TextStyle(
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),
                              if (!desistiu)
                                Positioned(
                                  right: -2,
                                  bottom: -2,
                                  child: Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      color: tokens.accent,
                                      shape: BoxShape.circle,
                                    ),
                                    child: Text(
                                      "$displayOrder",
                                      style: TextStyle(
                                        fontSize: 9,
                                        color: tokens.onAccent,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                          title: Row(
                            children: [
                              Expanded(
                                child: PlayerNameText(
                                  name: displayList[i]['name'].toString(),
                                  nameEffect:
                                      displayList[i]['name_effect']?.toString(),
                                  style: TextStyle(
                                    color: desistiu
                                        ? tokens.textMuted
                                        : tokens.textPrimary,
                                    fontWeight: FontWeight.bold,
                                    decoration: desistiu
                                        ? TextDecoration.lineThrough
                                        : TextDecoration.none,
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              if (desistiu)
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 8,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: tokens.surfaceAlt,
                                    borderRadius: BorderRadius.circular(tokens.chipRadius),
                                  ),
                                  child: Text(
                                    "Desistiu",
                                    style: TextStyle(
                                      color: tokens.textMuted,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 11,
                                    ),
                                  ),
                                )
                              else
                                OverallBadge(player: displayList[i]),
                            ],
                          ),
                          trailing: Icon(
                            desistiu ? Icons.undo : Icons.more_vert,
                            color: tokens.textMuted,
                          ),
                          onTap: () => onTapPlayer(displayList[i]),
                        ),
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
      ],
    );
  }
}
