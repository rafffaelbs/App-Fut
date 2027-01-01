import 'package:uuid/uuid.dart';
import 'supabase_permission_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_config.dart';
import 'cache_store.dart';
import '../../models/season_model.dart';
import '../../domain/services/permission_service.dart';
import '../../domain/repositories/action_logs_repository.dart';
import '../../domain/repositories/seasons_repository.dart';
import '../../services/offline_cooldown.dart';

/// Monta o payload para inserção de uma nova temporada.
Map<String, dynamic> buildCreateSeasonPayload({
  required String groupId,
  required String name,
  DateTime? startDate,
  DateTime? endDate,
  bool isActive = true,
}) {
  return {
    'id': const Uuid().v4(),
    'group_id': groupId,
    'name': name.trim(),
    'start_date': startDate != null
        ? "${startDate.year.toString().padLeft(4, '0')}-${startDate.month.toString().padLeft(2, '0')}-${startDate.day.toString().padLeft(2, '0')}"
        : null,
    'end_date': endDate != null
        ? "${endDate.year.toString().padLeft(4, '0')}-${endDate.month.toString().padLeft(2, '0')}-${endDate.day.toString().padLeft(2, '0')}"
        : null,
    'is_active': isActive,
  };
}

/// Repository for Seasons integrated with Supabase PostgreSQL.
class SupabaseSeasonsRepository implements SeasonsRepository {
  final SupabaseClient _client;
  final PermissionService _permissions;
  final CacheStore _cache;
  final ActionLogsRepository? _logs;

  SupabaseSeasonsRepository({
    SupabaseClient? client,
    PermissionService? permissions,
    CacheStore? cache,
    ActionLogsRepository? logsRepo,
  })  : _client = client ?? supabase,
        _permissions = permissions ?? SupabasePermissionService(),
        _cache = cache ?? CacheStore(),
        _logs = logsRepo;

  /// Lê imediatamente o cache local das temporadas do grupo (sem rede).
  @override
  Future<List<SeasonModel>?> getCachedSeasons(String groupId) async {
    final cached = await _cache.read('seasons:group:$groupId');
    if (cached != null) {
      return cached.asMapList().map(SeasonModel.fromMap).toList();
    }
    return null;
  }

  /// Lists all seasons for a group.
  @override
  Future<List<SeasonModel>> getSeasons(String groupId) async {
    final cacheKey = 'seasons:group:$groupId';
    if (OfflineCooldown.isOffline) {
      final cached = await getCachedSeasons(groupId);
      if (cached != null) return cached;
    }
    try {
      final response = await _client
          .from('seasons')
          .select()
          .eq('group_id', groupId)
          .order('is_active', ascending: false)
          .order('start_date', ascending: false)
          .timeout(const Duration(seconds: 8));

      OfflineCooldown.markOnline();
      final rows = (response as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      await _cache.write(cacheKey, rows);
      return rows.map(SeasonModel.fromMap).toList();
    } catch (e) {
      OfflineCooldown.recordError(e);
      final cached = await getCachedSeasons(groupId);
      if (cached != null) return cached;
      rethrow;
    }
  }

  /// Returns the active/current season of a group.
  Future<SeasonModel?> getCurrentSeason(String groupId) async {
    if (OfflineCooldown.isOffline) return null;
    try {
      final response = await _client
          .from('seasons')
          .select()
          .eq('group_id', groupId)
          .eq('is_active', true)
          .maybeSingle()
          .timeout(const Duration(seconds: 8));

      OfflineCooldown.markOnline();
      if (response == null) return null;
      return SeasonModel.fromMap(Map<String, dynamic>.from(response));
    } catch (e) {
      OfflineCooldown.recordError(e);
      rethrow;
    }
  }

  /// Creates a new season.
  Future<SeasonModel> createSeason({
    required String groupId,
    required String name,
    DateTime? startDate,
    DateTime? endDate,
    bool isActive = true,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Access denied: Only administrators can create seasons.',
    );

    if (isActive) {
      await _client
          .from('seasons')
          .update({'is_active': false})
          .eq('group_id', groupId);
    }

    final insertPayload = buildCreateSeasonPayload(
      groupId: groupId,
      name: name,
      startDate: startDate,
      endDate: endDate,
      isActive: isActive,
    );

    final response = await _client
        .from('seasons')
        .insert(insertPayload)
        .select()
        .single();

    final created = SeasonModel.fromMap(Map<String, dynamic>.from(response));
    await _logs?.log(
      groupId: groupId,
      action: ActionLogsRepository.actionSeasonCreate,
      details: {'season_id': created.id, 'name': created.name},
    );
    return created;
  }

  /// Updates an existing season.
  Future<SeasonModel> updateSeason(SeasonModel season) async {
    await _permissions.requireAdmin(
      season.groupId,
      'Access denied: Only administrators can edit season configurations.',
    );

    if (season.isActive) {
      await _client
          .from('seasons')
          .update({'is_active': false})
          .eq('group_id', season.groupId);
    }

    final response = await _client
        .from('seasons')
        .update(season.toMap(includeId: false))
        .eq('id', season.id)
        .select()
        .single();

    final updated = SeasonModel.fromMap(Map<String, dynamic>.from(response));
    await _logs?.log(
      groupId: season.groupId,
      action: ActionLogsRepository.actionSeasonUpdate,
      details: {'season_id': updated.id, 'name': updated.name},
    );
    return updated;
  }

  /// Deletes a season.
  Future<void> deleteSeason({
    required String groupId,
    required String seasonId,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Access denied: Only administrators can delete seasons.',
    );

    String? seasonName;
    try {
      final existing = await _client
          .from('seasons')
          .select('name')
          .eq('id', seasonId)
          .maybeSingle();
      seasonName = existing?['name']?.toString();
    } catch (_) {}

    await _client.from('seasons').delete().eq('id', seasonId);
    await _logs?.log(
      groupId: groupId,
      action: ActionLogsRepository.actionSeasonDelete,
      details: {
        'season_id': seasonId,
        if (seasonName != null && seasonName.isNotEmpty) 'name': seasonName,
      },
    );
  }
}
