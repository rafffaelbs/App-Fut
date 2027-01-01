import 'package:supabase_flutter/supabase_flutter.dart';

import '../../domain/repositories/conflicts_repository.dart';
import '../../models/group_conflict_model.dart';
import 'supabase_config.dart';

/// Implementação Supabase de [ConflictsRepository] (SH6 2.2).
///
/// Funciona mesmo se o script `004_conflitos.sql` ainda não tiver sido rodado:
/// detecta erro de tabela inexistente (`42P01` / `PGRST205`) e devolve fallback
/// seguro sem quebrar o app.
class SupabaseConflictsRepository implements ConflictsRepository {
  SupabaseConflictsRepository({SupabaseClient? client})
      : _client = client ?? supabase;

  final SupabaseClient _client;

  static bool isMissingTableError(Object error) {
    if (error is PostgrestException) {
      final code = error.code ?? '';
      if (code == '42P01' || code == 'PGRST205') return true;
      final msg = error.message.toLowerCase();
      if (msg.contains('group_conflicts') &&
          (msg.contains('does not exist') || msg.contains('could not find'))) {
        return true;
      }
    }
    return false;
  }

  @override
  Future<bool> createMatchConflict({
    required String groupId,
    required String? sessionId,
    required String itemId,
    required String existingId,
    required Map<String, dynamic> payload,
    String? uploadedByName,
  }) async {
    try {
      await _client.from('group_conflicts').upsert(
        {
          'group_id': groupId,
          if (sessionId != null) 'session_id': sessionId,
          'kind': 'match',
          'item_id': itemId,
          'existing_id': existingId,
          'payload': payload,
          if (uploadedByName != null && uploadedByName.isNotEmpty)
            'uploaded_by_name': uploadedByName,
        },
        onConflict: 'group_id,item_id',
        ignoreDuplicates: true,
      );
      return true;
    } catch (e) {
      if (isMissingTableError(e)) return false;
      rethrow;
    }
  }

  @override
  Future<List<GroupConflictModel>> getConflicts(String groupId) async {
    try {
      final response = await _client
          .from('group_conflicts')
          .select()
          .eq('group_id', groupId)
          .order('uploaded_at', ascending: false);
      return (response as List)
          .whereType<Map>()
          .map((e) => GroupConflictModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      if (isMissingTableError(e)) return const [];
      rethrow;
    }
  }

  @override
  Future<int> countPending(String groupId) async {
    try {
      final response = await _client
          .from('group_conflicts')
          .select('id')
          .eq('group_id', groupId)
          .eq('status', GroupConflictModel.statusPending);
      return (response as List).length;
    } catch (e) {
      if (isMissingTableError(e)) return 0;
      rethrow;
    }
  }

  @override
  Future<bool> claimDecision({
    required String conflictId,
    required String decision,
    String? decidedByName,
  }) async {
    final userId = SupabaseConfig.currentUserId;
    final response = await _client
        .from('group_conflicts')
        .update({
          'status': decision,
          if (userId != null) 'decided_by': userId,
          if (decidedByName != null && decidedByName.isNotEmpty)
            'decided_by_name': decidedByName,
          'decided_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', conflictId)
        .eq('status', GroupConflictModel.statusPending)
        .select('id');
    return (response as List).isNotEmpty;
  }

  @override
  Future<void> revertToPending(String conflictId) async {
    await _client.from('group_conflicts').update({
      'status': GroupConflictModel.statusPending,
      'decided_by': null,
      'decided_by_name': null,
      'decided_at': null,
    }).eq('id', conflictId);
  }
}
