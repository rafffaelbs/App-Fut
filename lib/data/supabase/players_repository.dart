import 'supabase_permission_service.dart';
import 'dart:typed_data';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';
import 'supabase_config.dart';
import 'cache_store.dart';
import 'action_logs_repository.dart';
import 'supabase_setup_outbox.dart';
import '../../models/cosmetic_effect.dart';
import '../../models/player_model.dart';
import '../../models/player_badge_model.dart';
import '../../utils/overall_calculator.dart';
import '../../domain/services/permission_service.dart';
import '../../domain/repositories/players_repository.dart';
import '../../services/offline_cooldown.dart';
import '../../domain/repositories/player_account_repository.dart';
import '../../domain/repositories/action_logs_repository.dart';

/// Nome do bucket público no Supabase Storage usado para os áudios
/// customizados de comemoração de gol. Precisa existir e ser público
/// para leitura (ver migração 005_goal_audio_and_action_logs.sql).
const String goalSoundsBucket = 'goal-sounds';

/// Ordem das operações de criar jogador fantasma (S1b): insere o jogador SEM
/// pedir a linha de volta (RETURNING), vincula ao grupo e só então lê por id.
/// Assim funciona antes e depois da policy `players_select` mais restrita.
Future<T> createGhostPlayerFlow<T>({
  required Future<void> Function() insertPlayer,
  required Future<void> Function() insertGroupMember,
  required Future<T> Function() fetchPlayer,
  required Future<void> Function() invalidateCache,
}) async {
  await insertPlayer();
  await insertGroupMember();
  final player = await fetchPlayer();
  await invalidateCache();
  return player;
}

/// Valida a permissão para atualizar dados/nome de um jogador:
/// - Se o nome NÃO mudou em relação ao banco, permite a atualização sem checar permissões de renomeação.
/// - Se o nome mudou:
///   - O dono real do perfil (creatorId no banco == usuário atual) pode renomear.
///   - Administrador pode renomear: se groupId informado, checa isAdmin(groupId);
///     se groupId nulo, busca os grupos do jogador via getPlayerGroupIds e permite se for admin em qualquer um.
///   - Outros casos: lança exceção de acesso negado.
Future<void> checkPlayerUpdatePermission({
  required PermissionService permissions,
  required String? currentUserId,
  required String? groupId,
  required PlayerModel player,
  required Future<PlayerModel?> Function(String playerId) getPlayerById,
  Future<List<String>> Function(String playerId)? getPlayerGroupIds,
}) async {
  final current = await getPlayerById(player.id);
  if (current == null) {
    throw Exception('Jogador não encontrado');
  }

  // 1. Só exige permissão de renomear se o nome mudou em relação ao banco.
  final nameChanged = player.name.trim() != current.name.trim();
  if (!nameChanged) {
    return;
  }

  // 2. Se o nome mudou: dono real (vindo do banco) pode renomear.
  // NUNCA confiar no player.creatorId passado pelo chamador.
  final isOwner = currentUserId != null &&
      current.creatorId != null &&
      current.creatorId == currentUserId;

  if (isOwner) {
    return;
  }

  // 3. Se não for dono, precisa ser admin.
  if (groupId != null && groupId.isNotEmpty) {
    final isAdmin = await permissions.isAdmin(groupId);
    if (isAdmin) {
      return;
    }
  } else if (getPlayerGroupIds != null) {
    final groupIds = await getPlayerGroupIds(player.id);
    for (final gid in groupIds) {
      if (await permissions.isAdmin(gid)) {
        return;
      }
    }
  }

  throw Exception(
    'Acesso negado: somente administradores ou o próprio jogador podem alterar o perfil.',
  );
}

/// Players repository integrated with Supabase PostgreSQL.
class SupabasePlayersRepository implements PlayersRepository, PlayerAccountRepository {
  final SupabaseClient _client;
  final CacheStore _cache;
  final PermissionService _permissions;
  final ActionLogsRepository _logs;
  final String? Function()? _currentUserIdProvider;
  final SupabaseSetupOutbox? _setupOutbox;
  static const _uuid = Uuid();

  SupabasePlayersRepository({
    SupabaseClient? client,
    CacheStore? cache,
    PermissionService? permissions,
    ActionLogsRepository? logsRepo,
    String? Function()? currentUserIdProvider,
    SupabaseSetupOutbox? setupOutbox,
  })  : _setupOutbox = setupOutbox,
        _client = client ?? supabase,
        _cache = cache ?? CacheStore(),
        _permissions = permissions ?? SupabasePermissionService(),
        _logs = logsRepo ?? SupabaseActionLogsRepository(client: client ?? supabase),
        _currentUserIdProvider = currentUserIdProvider;

  String? get _currentUserId =>
      _currentUserIdProvider != null ? _currentUserIdProvider() : _client.auth.currentUser?.id;

  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async {
    final cacheKey = 'players:group:$groupId';
    final cached = await _cache.read(cacheKey);
    if (cached != null) {
      final fromCache =
          cached.asMapList().map((m) => PlayerModel.fromMap(m)).toList();
      return _withPendingPlayers(groupId, fromCache);
    }
    final pendingOnly = await _withPendingPlayers(groupId, const []);
    if (pendingOnly.isNotEmpty) return pendingOnly;
    return null;
  }

  /// Returns every player linked to a given group.
  ///
  /// Supabase is always the source of truth. The local cache only kicks in
  /// if the network call fails (e.g. no connection) -- in that case we
  /// return the last known good result instead of an empty list.
  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) async {
    final list = await _fetchPlayersByGroup(groupId);
    return _withPendingPlayers(groupId, list);
  }

  /// Junta jogadores criados offline que ainda não subiram (senão sumiriam da
  /// lista assim que a internet voltasse, antes do envio terminar).
  Future<List<PlayerModel>> _withPendingPlayers(
      String groupId, List<PlayerModel> list) async {
    if (_setupOutbox == null) return list;
    try {
      final jobs = await SupabaseSetupOutbox.readAll();
      final ids = list.map((p) => p.id).toSet();
      final extra = <PlayerModel>[];
      for (final j in jobs) {
        if (j['kind'] != setupKindCreatePlayer) continue;
        if (j['group_id']?.toString() != groupId) continue;
        final payload = Map<String, dynamic>.from(j['payload'] as Map);
        final id = payload['id']?.toString() ?? '';
        if (id.isEmpty || ids.contains(id)) continue;
        extra.add(PlayerModel.fromMap(payload));
      }
      return extra.isEmpty ? list : [...list, ...extra];
    } catch (_) {
      return list;
    }
  }

  Future<List<PlayerModel>> _fetchPlayersByGroup(String groupId) async {
    final cacheKey = 'players:group:$groupId';

    if (OfflineCooldown.isOffline) {
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        return cached.asMapList().map((m) => PlayerModel.fromMap(m)).toList();
      }
    }

    try {
      final response = await _client
          .from('group_members')
          .select('players(*)')
          .eq('group_id', groupId)
          .timeout(const Duration(seconds: 8));

      OfflineCooldown.markOnline();
      final List<Map<String, dynamic>> rawPlayers = [];
      for (final item in (response as List)) {
        if (item is Map && item['players'] is Map) {
          rawPlayers.add(Map<String, dynamic>.from(item['players']));
        }
      }

      if (rawPlayers.isNotEmpty) {
        await _cache.write(cacheKey, rawPlayers);
        return rawPlayers.map((m) => PlayerModel.fromMap(m)).toList();
      }
      // Consulta ok, mas o grupo não tem elenco: devolve vazio. Nunca busca
      // `players` sem filtro (misturava jogadores de outros grupos no cache).
      return [];
    } catch (e) {
      OfflineCooldown.recordError(e);
      // Network/query failure: fall back to the cache below instead of throwing.
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        return cached.asMapList().map((m) => PlayerModel.fromMap(m)).toList();
      }
    }

    // Fallback: fetch every row from `players` if group_members is empty.
    try {
      final response = await _client
          .from('players')
          .select()
          .timeout(const Duration(seconds: 8));
      final rawPlayers = (response as List)
          .whereType<Map>()
          .map((item) => Map<String, dynamic>.from(item))
          .toList();
      await _cache.write(cacheKey, rawPlayers);
      return rawPlayers.map((m) => PlayerModel.fromMap(m)).toList();
    } catch (_) {
      final cached = await _cache.read(cacheKey);
      if (cached != null) {
        return cached.asMapList().map((m) => PlayerModel.fromMap(m)).toList();
      }
      return [];
    }
  }

  /// Creates a "Ghost Player" (no linked user account yet).
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) async {
    final insertPayload = <String, dynamic>{
      'id': _uuid.v4(),
      'creator_id': null,
      'name': name.trim(),
    };

    final playerId = insertPayload['id'] as String;

    final setup = _setupOutbox;
    // Sem internet (já detectado): guarda no aparelho na hora, sem esperar.
    if (setup != null && OfflineCooldown.isOffline) {
      return _createGhostPlayerOffline(setup, groupId, insertPayload);
    }

    try {
      final created = await createGhostPlayerFlow<PlayerModel>(
        // Sem .select(): não pede a linha de volta (S1b).
        insertPlayer: () => _client.from('players').insert(insertPayload),
        insertGroupMember: () => _client.from('group_members').insert({
          'group_id': groupId,
          'player_id': playerId,
          'role': 'member',
        }),
        fetchPlayer: () async {
          final player = await getPlayerById(playerId);
          if (player == null) {
            throw Exception(
                'Jogador criado, mas não foi possível lê-lo de volta.');
          }
          return player;
        },
        invalidateCache: () => _cache.invalidate('players:group:$groupId'),
      ).timeout(const Duration(seconds: 15));

      await _logs.log(
        groupId: groupId,
        action: ActionLogsRepository.actionPlayerCreate,
        targetPlayerId: created.id,
        details: {'name': created.name},
      );
      return created;
    } catch (e) {
      // Só falta de internet vira fila. Erro do servidor (permissão, dado
      // inválido) continua aparecendo para o usuário.
      if (setup != null && OfflineCooldown.isNetworkError(e)) {
        OfflineCooldown.recordError(e);
        return _createGhostPlayerOffline(setup, groupId, insertPayload);
      }
      rethrow;
    }
  }

  /// Guarda o jogador na fila (`pending_setup_v1`) e já o coloca no cache local
  /// para aparecer no elenco e no seletor de presentes. O mesmo id é reenviado
  /// depois (duplicado = sucesso), então nunca cria dois.
  Future<PlayerModel> _createGhostPlayerOffline(
    SupabaseSetupOutbox setup,
    String groupId,
    Map<String, dynamic> payload,
  ) async {
    await setup.enqueue(
      kind: setupKindCreatePlayer,
      groupId: groupId,
      payload: payload,
    );
    final cacheKey = 'players:group:$groupId';
    final cached = await _cache.read(cacheKey);
    final rows = cached?.asMapList() ?? <Map<String, dynamic>>[];
    if (!rows.any((r) => r['id']?.toString() == payload['id'])) {
      rows.add({...payload, 'created_at': DateTime.now().toIso8601String()});
      await _cache.write(cacheKey, rows);
    }
    return PlayerModel.fromMap(payload);
  }

  /// Creates or links a player to a user account.
  Future<PlayerModel> createPlayerWithUser({
    required String groupId,
    required String userId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
    String role = 'member',
  }) async {
    final insertPayload = <String, dynamic>{
      'id': _uuid.v4(),
      'creator_id': userId,
      'name': name.trim(),
    };

    final playerResp = await _client
        .from('players')
        .insert(insertPayload)
        .select()
        .single();

    final player = PlayerModel.fromMap(Map<String, dynamic>.from(playerResp));

    await _client.from('group_members').insert({
      'group_id': groupId,
      'player_id': player.id,
      'role': role,
    });

    return player;
  }

  Future<List<String>> _getPlayerGroupIds(String playerId) async {
    try {
      final memberships = await _client
          .from('group_members')
          .select('group_id')
          .eq('player_id', playerId);
      final groupIds = <String>[];
      for (final m in (memberships as List)) {
        if (m is Map && m['group_id'] != null) {
          groupIds.add(m['group_id'].toString());
        }
      }
      return groupIds;
    } catch (_) {
      return <String>[];
    }
  }

  /// Updates a player's data.
  Future<PlayerModel> updatePlayer(PlayerModel player, {String? groupId}) async {
    await checkPlayerUpdatePermission(
      permissions: _permissions,
      currentUserId: _currentUserId,
      groupId: groupId,
      player: player,
      getPlayerById: (id) => getPlayerById(id),
      getPlayerGroupIds: _getPlayerGroupIds,
    );

    PlayerModel? before;
    try {
      before = await getPlayerById(player.id);
    } catch (_) {}

    final updatePayload = <String, dynamic>{
      'name': player.name.trim(),
      'icon': player.icon,
      'manual_badges': player.manualBadges.map((b) => b.toMap()).toList(),
    };

    final response = await _client
        .from('players')
        .update(updatePayload)
        .eq('id', player.id)
        .select()
        .single();

    String? resolvedGroupId = groupId;
    if (groupId != null && groupId.isNotEmpty) {
      await _cache.invalidate('players:group:$groupId');
    } else {
      final groupIds = await _getPlayerGroupIds(player.id);
      if (groupIds.isNotEmpty) resolvedGroupId = groupIds.first;
      for (final gid in groupIds) {
        await _cache.invalidate('players:group:$gid');
      }
    }

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    if (resolvedGroupId != null && resolvedGroupId.isNotEmpty) {
      final changedFields = <String>[];
      if (before == null || before.name.trim() != updated.name.trim()) {
        changedFields.add('nome');
      }
      if (before == null || before.icon != updated.icon) {
        changedFields.add('foto');
      }
      if (changedFields.isNotEmpty) {
        await _logs.log(
          groupId: resolvedGroupId,
          action: ActionLogsRepository.actionPlayerUpdate,
          targetPlayerId: updated.id,
          details: {'name': updated.name, 'fields': changedFields},
        );
      }
      if (before != null) {
        final oldTitles = before.manualBadges.map((b) => b.title).toSet();
        final newTitles = updated.manualBadges.map((b) => b.title).toSet();
        for (final added in newTitles.difference(oldTitles)) {
          await _logs.log(
            groupId: resolvedGroupId,
            action: ActionLogsRepository.actionBadgeGrant,
            targetPlayerId: updated.id,
            details: {'title': added, 'name': updated.name},
          );
        }
        for (final removed in oldTitles.difference(newTitles)) {
          await _logs.log(
            groupId: resolvedGroupId,
            action: ActionLogsRepository.actionBadgeRevoke,
            targetPlayerId: updated.id,
            details: {'title': removed, 'name': updated.name},
          );
        }
      }
    }

    return updated;
  }

  /// Atualiza o ícone de um jogador.
  /// Chamado tanto por admins quanto pelo próprio jogador em seu perfil.
  Future<PlayerModel> setPlayerIcon({
    required String playerId,
    required String? iconPath,
  }) async {
    final response = await _client
        .from('players')
        .update({'icon': iconPath})
        .eq('id', playerId)
        .select()
        .single();

    return PlayerModel.fromMap(Map<String, dynamic>.from(response));
  }

  /// Define ou limpa o áudio customizado de gol de um jogador (nome do asset em assets/audio/).
  /// Se [audioFileName] for null ou vazio, o campo goal_sound_url é definido como null (padrão).
  Future<PlayerModel> setGoalSound({
    required String playerId,
    required String? audioFileName,
    String? groupId,
  }) async {
    final soundVal = (audioFileName != null && audioFileName.isNotEmpty)
        ? audioFileName
        : null;

    final response = await _client
        .from('players')
        .update({'goal_sound_url': soundVal})
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));

    if (groupId != null && groupId.isNotEmpty) {
      await _logs.log(
        groupId: groupId,
        action: soundVal != null
            ? ActionLogsRepository.actionGoalSoundSet
            : ActionLogsRepository.actionGoalSoundClear,
        targetPlayerId: playerId,
        details: soundVal != null ? {'audio': soundVal} : const {},
      );
    }

    return updated;
  }


  /// Unlinks a player from a group.
  Future<void> removePlayerFromGroup({
    required String groupId,
    required String playerId,
  }) async {
    String? playerName;
    try {
      final existing = await getPlayerById(playerId);
      playerName = existing?.name;
    } catch (_) {}

    await _client
        .from('group_members')
        .delete()
        .eq('group_id', groupId)
        .eq('player_id', playerId);

    await _cache.invalidate('players:group:$groupId');

    await _logs.log(
      groupId: groupId,
      action: ActionLogsRepository.actionMemberRemove,
      targetPlayerId: playerId,
      details: {
        if (playerName != null && playerName.isNotEmpty) 'name': playerName,
      },
    );
  }

  /// Sets/updates the linking email of a "ghost" player (no login yet).
  /// Once that person signs up or logs in with the same email, the profile
  /// gets automatically linked (see 004_auth_and_permissions.sql).
  Future<PlayerModel> linkEmailToPlayer({
    required String playerId,
    required String email,
  }) async {
    final response = await _client
        .from('players')
        .update({'email': email.trim().toLowerCase()})
        .eq('id', playerId)
        .select()
        .single();
    return PlayerModel.fromMap(Map<String, dynamic>.from(response));
  }

  /// Call this right after login/signup: automatically links the current
  /// user to any "ghost" player that already has their email saved.
  Future<List<PlayerModel>> claimGhostProfiles() async {
    try {
      final response = await _client
          .rpc('claim_ghost_profile')
          .timeout(const Duration(seconds: 8));
      OfflineCooldown.markOnline();
      return (response as List)
          .whereType<Map>()
          .map((e) => PlayerModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      OfflineCooldown.recordError(e);
      rethrow;
    }
  }

  /// Returns the player(s) already linked to the current authenticated account.
  Future<List<PlayerModel>> getMyPlayers() async {
    final currentUserId = _client.auth.currentUser?.id;
    if (currentUserId == null) return [];
    try {
      final response = await _client
          .from('players')
          .select()
          .eq('creator_id', currentUserId)
          .timeout(const Duration(seconds: 8));
      OfflineCooldown.markOnline();
      return (response as List)
          .whereType<Map>()
          .map((e) => PlayerModel.fromMap(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      OfflineCooldown.recordError(e);
      rethrow;
    }
  }

  /// Mapeia a extensão do arquivo para um mime type que o Storage aceita
  /// (o bucket só permite os tipos "oficiais" -- "audio/mp3" não é um
  /// mime type válido, por isso o upload de .mp3 tem que ir como audio/mpeg).
  static String _mimeTypeForExtension(String ext) {
    switch (ext.toLowerCase().replaceAll('.', '')) {
      case 'mp3':
        return 'audio/mpeg';
      case 'wav':
        return 'audio/wav';
      case 'ogg':
        return 'audio/ogg';
      case 'm4a':
        return 'audio/mp4';
      default:
        return 'audio/mpeg';
    }
  }

  /// Faz upload de um áudio customizado de gol para o Storage e associa
  /// a URL pública ao jogador. Somente admins do grupo podem chamar isso
  /// -- a checagem aqui é só para a UI reagir rápido; a garantia real é
  /// a policy de Storage/RLS (ver 005_goal_audio_and_action_logs.sql).
  Future<PlayerModel> uploadGoalSound({
    required String groupId,
    required String playerId,
    required Uint8List fileBytes,
    required String fileExtension,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem definir áudios de gol.',
    );

    final ext = fileExtension.replaceAll('.', '').toLowerCase();
    final path = '$playerId/goal_${DateTime.now().millisecondsSinceEpoch}.$ext';

    await _client.storage.from(goalSoundsBucket).uploadBinary(
          path,
          fileBytes,
          fileOptions: FileOptions(
            upsert: true,
            contentType: _mimeTypeForExtension(ext),
          ),
        );

    final publicUrl = _client.storage.from(goalSoundsBucket).getPublicUrl(path);

    final response = await _client
        .from('players')
        .update({'goal_sound_url': publicUrl})
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: ActionLogsRepository.actionGoalSoundSet,
      targetPlayerId: playerId,
      details: {'url': publicUrl},
    );
    return updated;
  }

  /// Remove o áudio customizado de gol de um jogador (volta a usar o som genérico).
  Future<PlayerModel> clearGoalSound({
    required String groupId,
    required String playerId,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem remover áudios de gol.',
    );

    final response = await _client
        .from('players')
        .update({'goal_sound_url': null})
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: ActionLogsRepository.actionGoalSoundClear,
      targetPlayerId: playerId,
    );
    return updated;
  }

  /// Define (ou remove, se [effect] for null) o efeito visual do nome de
  /// um jogador. Somente admins do grupo podem chamar isso -- a checagem
  /// aqui é só para a UI reagir rápido; a garantia real é a policy de
  /// RLS (ver 006_player_effects.sql).
  Future<PlayerModel> setNameEffect({
    required String groupId,
    required String playerId,
    required String? effect,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem definir efeitos de nome.',
    );
    if (effect != null && !PlayersRepository.validNameEffects.contains(effect)) {
      throw ArgumentError('Efeito de nome inválido: $effect');
    }

    final response = await _client
        .from('players')
        .update({'name_effect': effect})
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: ActionLogsRepository.actionNameEffectSet,
      targetPlayerId: playerId,
      details: {'effect': effect},
    );
    return updated;
  }

  /// Define/remove o selo de "craque do mês" (só aparece no pódio do ranking).
  /// Somente admins do grupo podem chamar isso.
  Future<PlayerModel> setMonthlyHighlight({
    required String groupId,
    required String playerId,
    required bool value,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem definir o selo de craque do mês.',
    );

    final response = await _client
        .from('players')
        .update({'monthly_highlight': value})
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: ActionLogsRepository.actionMonthlyHighlightSet,
      targetPlayerId: playerId,
      details: {'value': value},
    );
    return updated;
  }

  /// Grava os cosméticos nas colunas novas (`golden_ball`, `name_effect`,
  /// `monthly_star_count`). **Depende da migração 001_cosmetics.sql**: antes
  /// dela, o Supabase rejeita o update. Somente admins do grupo.
  Future<PlayerModel> setCosmetics({
    required String groupId,
    required String playerId,
    required bool goldenBall,
    required CosmeticEffect nameEffect,
    required int monthlyStarCount,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem definir cosméticos.',
    );
    if (monthlyStarCount < 0 || monthlyStarCount > 6) {
      throw ArgumentError('Estrelas do Craque do Mês devem estar entre 0 e 6.');
    }

    final payload = <String, dynamic>{
      'golden_ball': goldenBall,
      'name_effect': nameEffect.dbValue,
      'monthly_star_count': monthlyStarCount,
    };
    final response = await _client
        .from('players')
        .update(payload)
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: 'cosmetics_set',
      targetPlayerId: playerId,
      details: payload,
    );
    return updated;
  }

  /// Define (ou limpa) os atributos da comunidade de um jogador (RIT, FIN,
  /// PAS, DRI, DEF, FIS de 0 a 100 + override opcional da Nota da Comunidade).
  /// Somente admins do grupo podem chamar isso -- a checagem aqui é só para a
  /// UI reagir rápido; a garantia real é a policy de RLS de `players`.
  ///
  /// Campos nulos limpam a coluna correspondente.
  Future<PlayerModel> setCommunityAttributes({
    required String groupId,
    required String playerId,
    required CommunityAttributes attributes,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem editar os atributos da comunidade.',
    );

    for (final key in kAttributeKeys) {
      final v = attributes.valueOf(key);
      if (v != null && (v < 0 || v > 100)) {
        throw ArgumentError('${kAttributeLabels[key]} deve estar entre 0 e 100.');
      }
    }
    final o = attributes.ratingOverride;
    if (o != null && (o < 0 || o > 100)) {
      throw ArgumentError('A nota da comunidade (override) deve estar entre 0 e 100.');
    }

    final payload = <String, dynamic>{
      'community_pac': attributes.pac,
      'community_sho': attributes.sho,
      'community_pas': attributes.pas,
      'community_dri': attributes.dri,
      'community_def': attributes.def,
      'community_phy': attributes.phy,
      'community_rating_override': attributes.ratingOverride,
    };

    final response = await _client
        .from('players')
        .update(payload)
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: ActionLogsRepository.actionCommunityAttributesSet,
      targetPlayerId: playerId,
      details: payload,
    );
    return updated;
  }

  /// Fetches a specific player by its internal UUID.
  Future<PlayerModel?> getPlayerById(String playerId) async {
    final response = await _client
        .from('players')
        .select()
        .eq('id', playerId)
        .maybeSingle();

    if (response == null) return null;
    return PlayerModel.fromMap(Map<String, dynamic>.from(response));
  }

  /// Atualiza um ou mais campos dentro do jsonb `advanced_stats` do jogador.
  ///
  /// Usa merge (JSONB ||) para preservar chaves existentes não mencionadas.
  /// Suporta: `name_effect_extra` ('fire'|'diamond'), `craque_mes_count` (int).
  ///
  /// Somente admins do grupo podem chamar isso.
  Future<PlayerModel> setAdvancedStat({
    required String groupId,
    required String playerId,
    required Map<String, dynamic> patch,
  }) async {
    await _permissions.requireAdmin(
      groupId,
      'Acesso negado: somente administradores podem editar advanced_stats.',
    );

    // Busca o valor atual para fazer o merge manual (Supabase REST não suporta || diretamente)
    final current = await getPlayerById(playerId);
    final merged = {
      ...Map<String, dynamic>.from(current?.advancedStats ?? {}),
      ...patch,
    };
    // Remove chaves cujo valor é null (limpeza)
    merged.removeWhere((_, v) => v == null);

    final response = await _client
        .from('players')
        .update({'advanced_stats': merged})
        .eq('id', playerId)
        .select()
        .single();

    final updated = PlayerModel.fromMap(Map<String, dynamic>.from(response));
    await _logs.log(
      groupId: groupId,
      action: 'advanced_stat_set',
      targetPlayerId: playerId,
      details: patch,
    );
    return updated;
  }
}
