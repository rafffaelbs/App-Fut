/// Entrada de auditoria da tabela `group_action_logs`.
class ActionLogEntry {
  const ActionLogEntry({
    required this.id,
    required this.groupId,
    required this.actorId,
    this.actorPlayerId,
    required this.action,
    this.targetPlayerId,
    this.details = const {},
    required this.createdAt,
  });

  final String id;
  final String groupId;
  final String actorId;
  final String? actorPlayerId;
  final String action;
  final String? targetPlayerId;
  final Map<String, dynamic> details;
  final DateTime createdAt;

  factory ActionLogEntry.fromMap(Map<String, dynamic> map) {
    final rawDetails = map['details'];
    final details = rawDetails is Map
        ? Map<String, dynamic>.from(rawDetails)
        : const <String, dynamic>{};
    final rawDate = map['created_at']?.toString();
    final createdAt = (rawDate != null ? DateTime.tryParse(rawDate) : null) ??
        DateTime.fromMillisecondsSinceEpoch(0);
    return ActionLogEntry(
      id: (map['id'] ?? '').toString(),
      groupId: (map['group_id'] ?? '').toString(),
      actorId: (map['actor_id'] ?? '').toString(),
      actorPlayerId: map['actor_player_id']?.toString(),
      action: (map['action'] ?? '').toString(),
      targetPlayerId: map['target_player_id']?.toString(),
      details: details,
      createdAt: createdAt.toLocal(),
    );
  }
}
