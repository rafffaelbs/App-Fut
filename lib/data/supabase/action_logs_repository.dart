import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import '../../domain/repositories/action_logs_repository.dart';
import '../../models/action_log_entry.dart';

/// Repositório para a tabela `group_action_logs` (auditoria de ações
/// administrativas). Ver 005_goal_audio_and_action_logs.sql.
///
/// Chamadas de escrita nunca devem derrubar o fluxo principal: um log que falha
/// não pode impedir a ação em si (por isso `log` engole exceções).
class SupabaseActionLogsRepository implements ActionLogsRepository {
  final SupabaseClient _client;
  final Map<String, String?> _actorPlayerIdCache = {};

  SupabaseActionLogsRepository({SupabaseClient? client})
      : _client = client ?? supabase;

  Future<String?> _resolveActorPlayerId(String groupId, String actorId) async {
    final key = '$groupId:$actorId';
    if (_actorPlayerIdCache.containsKey(key)) {
      return _actorPlayerIdCache[key];
    }
    try {
      final response = await _client
          .from('group_members')
          .select('player_id, players!inner(creator_id)')
          .eq('group_id', groupId)
          .eq('players.creator_id', actorId)
          .maybeSingle();
      final playerId = response?['player_id']?.toString();
      _actorPlayerIdCache[key] = playerId;
      return playerId;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> log({
    required String groupId,
    required String action,
    String? targetPlayerId,
    Map<String, dynamic> details = const {},
  }) async {
    final actorId = SupabaseConfig.currentUserId;
    if (actorId == null) return; // sem sessão, não há o que auditar

    try {
      final actorPlayerId = await _resolveActorPlayerId(groupId, actorId);
      await _client.from('group_action_logs').insert({
        'group_id': groupId,
        'actor_id': actorId,
        if (actorPlayerId != null && actorPlayerId.isNotEmpty)
          'actor_player_id': actorPlayerId,
        'action': action,
        if (targetPlayerId != null) 'target_player_id': targetPlayerId,
        'details': details,
      });
    } catch (e) {
      // Nunca deixa uma falha de log quebrar a ação principal do usuário.
    }
  }

  @override
  Future<List<ActionLogEntry>> getLogs(
    String groupId, {
    int limit = 50,
    int offset = 0,
    String? actorId,
    String? action,
  }) async {
    var query = _client
        .from('group_action_logs')
        .select()
        .eq('group_id', groupId);
    if (actorId != null && actorId.isNotEmpty) {
      query = query.eq('actor_id', actorId);
    }
    if (action != null && action.isNotEmpty) {
      query = query.eq('action', action);
    }
    final response = await query
        .order('created_at', ascending: false)
        .range(offset, offset + limit - 1);
    return (response as List)
        .whereType<Map>()
        .map((e) => ActionLogEntry.fromMap(Map<String, dynamic>.from(e)))
        .toList();
  }

  /// Retorna os últimos logs do grupo (somente admins conseguem ler, via RLS).
  Future<List<Map<String, dynamic>>> getRecentLogs(
    String groupId, {
    int limit = 100,
  }) async {
    final response = await _client
        .from('group_action_logs')
        .select()
        .eq('group_id', groupId)
        .order('created_at', ascending: false)
        .limit(limit);
    return (response as List)
        .whereType<Map>()
        .map((e) => Map<String, dynamic>.from(e))
        .toList();
  }
}
