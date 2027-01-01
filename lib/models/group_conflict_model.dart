/// Registro da tabela `group_conflicts` (SH6 2.2).
class GroupConflictModel {
  static const String statusPending = 'pending';
  static const String statusKeepFirst = 'keep_first';
  static const String statusKeepBoth = 'keep_both';
  static const String statusReplaced = 'replaced';

  const GroupConflictModel({
    required this.id,
    required this.groupId,
    this.sessionId,
    required this.kind,
    required this.itemId,
    required this.existingId,
    required this.payload,
    required this.uploadedBy,
    this.uploadedByName,
    required this.uploadedAt,
    required this.status,
    this.decidedBy,
    this.decidedByName,
    this.decidedAt,
  });

  final String id;
  final String groupId;
  final String? sessionId;
  final String kind;
  final String itemId;
  final String existingId;
  final Map<String, dynamic> payload;
  final String uploadedBy;
  final String? uploadedByName;
  final DateTime uploadedAt;
  final String status;
  final String? decidedBy;
  final String? decidedByName;
  final DateTime? decidedAt;

  bool get isPending => status == statusPending;

  factory GroupConflictModel.fromMap(Map<String, dynamic> map) {
    final rawPayload = map['payload'];
    return GroupConflictModel(
      id: (map['id'] ?? '').toString(),
      groupId: (map['group_id'] ?? '').toString(),
      sessionId: map['session_id']?.toString(),
      kind: (map['kind'] ?? 'match').toString(),
      itemId: (map['item_id'] ?? '').toString(),
      existingId: (map['existing_id'] ?? '').toString(),
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const <String, dynamic>{},
      uploadedBy: (map['uploaded_by'] ?? '').toString(),
      uploadedByName: map['uploaded_by_name']?.toString(),
      uploadedAt: (DateTime.tryParse(map['uploaded_at']?.toString() ?? '') ??
              DateTime.fromMillisecondsSinceEpoch(0))
          .toLocal(),
      status: (map['status'] ?? statusPending).toString(),
      decidedBy: map['decided_by']?.toString(),
      decidedByName: map['decided_by_name']?.toString(),
      decidedAt: map['decided_at'] != null
          ? DateTime.tryParse(map['decided_at'].toString())?.toLocal()
          : null,
    );
  }
}
