import 'package:flutter/material.dart';
import '../../models/session_model.dart';
import '../../theme/app_theme_tokens.dart';
import '../shared/app_card.dart';
import 'stacked_avatars.dart';

class SessionListTile extends StatelessWidget {
  final SessionModel session;
  final VoidCallback onOpen;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final VoidCallback? onPayment;
  final bool showActions;
  final List<Map<String, dynamic>> participants;

  const SessionListTile({
    super.key,
    required this.session,
    required this.onOpen,
    this.onEdit,
    this.onDelete,
    this.onPayment,
    this.showActions = true,
    this.participants = const [],
  });

  @override
  Widget build(BuildContext context) {
    final tokens = context.appTokens;
    return AppCard(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      onTap: onOpen,
      child: Row(
        children: [
          CircleAvatar(
            backgroundColor: tokens.surfaceAlt,
            child: Icon(Icons.sports_soccer, color: tokens.textMuted),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        session.title,
                        style: TextStyle(
                          fontFamily: tokens.bodyFontFamily,
                          color: tokens.textPrimary,
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Row(
                  children: [
                    Icon(
                      Icons.calendar_today,
                      size: 13,
                      color: tokens.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      session.date,
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: tokens.textMuted,
                        fontSize: 12,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Icon(
                      Icons.people,
                      size: 14,
                      color: tokens.textMuted,
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${session.playerCount}x${session.playerCount}',
                      style: TextStyle(
                        fontFamily: tokens.bodyFontFamily,
                        color: tokens.textMuted,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
                if (participants.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  StackedAvatars(players: participants),
                ],
              ],
            ),
          ),
          if (showActions &&
              (onPayment != null || onEdit != null || onDelete != null))
            PopupMenuButton<String>(
              icon: Icon(
                Icons.more_vert,
                color: tokens.textMuted,
              ),
              color: tokens.surface,
              onSelected: (String value) {
                if (value == 'payment') {
                  onPayment?.call();
                } else if (value == 'edit') {
                  onEdit?.call();
                } else if (value == 'delete') {
                  onDelete?.call();
                }
              },
              itemBuilder: (BuildContext context) => <PopupMenuEntry<String>>[
                if (onPayment != null)
                  PopupMenuItem<String>(
                    value: 'payment',
                    child: Row(
                      children: [
                        Icon(
                          Icons.pix,
                          color: tokens.accentText,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Pagamento',
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                      ],
                    ),
                  ),
                if (onEdit != null)
                  PopupMenuItem<String>(
                    value: 'edit',
                    child: Row(
                      children: [
                        Icon(
                          Icons.edit,
                          color: tokens.textPrimary,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Editar',
                          style: TextStyle(color: tokens.textPrimary),
                        ),
                      ],
                    ),
                  ),
                if (onDelete != null)
                  PopupMenuItem<String>(
                    value: 'delete',
                    child: Row(
                      children: [
                        Icon(
                          Icons.delete,
                          color: tokens.error,
                          size: 20,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          'Excluir',
                          style: TextStyle(
                            color: tokens.error,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
