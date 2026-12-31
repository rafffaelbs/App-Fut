import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/milestone_update.dart';
import '../../theme/app_theme_tokens.dart';
import 'app_card.dart';
import 'app_state_views.dart';

class NotificationsSheet extends StatefulWidget {
  final String groupId;
  final String myPlayerId;
  final String playerName;
  final List<MilestoneUpdate> myUpdates;
  final VoidCallback? onCleared;

  const NotificationsSheet({
    super.key,
    required this.groupId,
    required this.myPlayerId,
    required this.playerName,
    required this.myUpdates,
    this.onCleared,
  });

  static Future<void> show({
    required BuildContext context,
    required String groupId,
    required String myPlayerId,
    required String playerName,
    required List<MilestoneUpdate> myUpdates,
    VoidCallback? onCleared,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => NotificationsSheet(
        groupId: groupId,
        myPlayerId: myPlayerId,
        playerName: playerName,
        myUpdates: myUpdates,
        onCleared: onCleared,
      ),
    );
  }

  @override
  State<NotificationsSheet> createState() => _NotificationsSheetState();
}

class _NotificationsSheetState extends State<NotificationsSheet> {
  @override
  void initState() {
    super.initState();
    _markAsRead();
  }

  Future<void> _markAsRead() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        'last_seen_notif_${widget.groupId}_${widget.myPlayerId}',
        DateTime.now().toIso8601String(),
      );
      widget.onCleared?.call();
    } catch (_) {}
  }

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    final diff = now.difference(d);
    if (diff.inDays == 0) return 'Hoje';
    if (diff.inDays == 1) return 'Ontem';
    if (diff.inDays < 7) return 'Há ${diff.inDays} dias';
    return '${d.day.toString().padLeft(2, '0')}/${d.month.toString().padLeft(2, '0')}/${d.year}';
  }

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    final updates = widget.myUpdates;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: BoxDecoration(
        color: tokens.bg,
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(tokens.cardRadius),
        ),
        border: Border(
          top: BorderSide(color: tokens.border, width: tokens.borderWidth),
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Drag handle
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: tokens.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),

          // Header
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 16, 12),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: tokens.accentSoft,
                    borderRadius: BorderRadius.circular(tokens.controlRadius),
                    border: Border.all(
                      color: tokens.accent.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Icon(
                    Icons.notifications_active,
                    color: tokens.accentText,
                    size: 22,
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Minhas Notificações',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Atualizações de ${widget.playerName}',
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textMuted,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.close, color: tokens.textMuted),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          Divider(color: tokens.border, height: 1),

          // List or Empty
          Flexible(
            child: updates.isEmpty
                ? const AppEmptyState(
                    icon: Icons.emoji_events_outlined,
                    title: 'Nenhuma notificação por enquanto',
                    subtitle:
                        'Suas marcas de gols, jogos e feitos especiais aparecerão aqui conforme você joga!',
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
                    itemCount: updates.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 10),
                    itemBuilder: (context, i) {
                      final item = updates[i];
                      return AppCard(
                        padding: const EdgeInsets.all(14),
                        borderColor: item.color.withValues(alpha: 0.4),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: item.color.withValues(alpha: 0.15),
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: item.color.withValues(alpha: 0.5),
                                ),
                              ),
                              child: Icon(item.icon, color: item.color, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title.replaceAll(
                                            widget.playerName,
                                            'Você',
                                          ),
                                          style: TextStyle(
                                            fontFamily: tokens.bodyFontFamily,
                                            color: tokens.textPrimary,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 14,
                                          ),
                                        ),
                                      ),
                                      Text(
                                        _formatDate(item.date),
                                        style: TextStyle(
                                          fontFamily: tokens.bodyFontFamily,
                                          color: tokens.textMuted,
                                          fontSize: 11,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    item.description,
                                    style: TextStyle(
                                      fontFamily: tokens.bodyFontFamily,
                                      color: tokens.textMuted,
                                      fontSize: 12,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}
