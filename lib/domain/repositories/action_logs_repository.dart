import '../../models/action_log_entry.dart';

abstract class ActionLogsRepository {
  static const String actionMatchCreate = 'match_create';
  static const String actionMatchUpdate = 'match_update';
  static const String actionMatchDelete = 'match_delete';
  static const String actionSessionCreate = 'session_create';
  static const String actionSessionUpdate = 'session_update';
  static const String actionSessionDelete = 'session_delete';
  static const String actionSeasonCreate = 'season_create';
  static const String actionSeasonUpdate = 'season_update';
  static const String actionSeasonDelete = 'season_delete';
  static const String actionPlayerCreate = 'player_create';
  static const String actionPlayerUpdate = 'player_update';
  static const String actionBadgeGrant = 'badge_grant';
  static const String actionBadgeRevoke = 'badge_revoke';
  static const String actionGoalSoundSet = 'goal_sound_set';
  static const String actionGoalSoundClear = 'goal_sound_clear';
  static const String actionNameEffectSet = 'name_effect_set';
  static const String actionMonthlyHighlightSet = 'monthly_highlight_set';
  static const String actionCommunityAttributesSet = 'community_attributes_set';
  static const String actionRoleChange = 'role_change';
  static const String actionMemberRemove = 'member_remove';
  static const String actionJoinApprove = 'join_approve';
  static const String actionJoinReject = 'join_reject';
  static const String actionShareLinkRotate = 'share_link_rotate';
  static const String actionShareLinkRevoke = 'share_link_revoke';
  static const String actionGroupUpdate = 'group_update';
  static const String actionSessionTakeover = 'session_takeover';
  static const String actionConflictDecided = 'conflict_decided';

  Future<void> log({
    required String groupId,
    required String action,
    String? targetPlayerId,
    Map<String, dynamic> details = const {},
  });

  /// Lista logs do grupo do mais novo para o mais antigo, com paginação e filtros.
  Future<List<ActionLogEntry>> getLogs(
    String groupId, {
    int limit = 50,
    int offset = 0,
    String? actorId,
    String? action,
  });
}
