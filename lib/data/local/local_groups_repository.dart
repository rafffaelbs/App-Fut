import 'dart:math';

import 'package:drift/drift.dart';
import 'package:uuid/uuid.dart';

import '../../domain/repositories/groups_repository.dart';
import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import 'app_database.dart';

/// Implementação local (SQLite/drift) de [GroupsRepository] para o app público.
class LocalGroupsRepository implements GroupsRepository {
  /// Identificador padrão do dono local quando nenhum provedor de usuário é passado.
  static const String defaultLocalUserId = 'local_owner';

  final AppDatabase _db;
  final String? Function()? _currentUserIdProvider;
  final Uuid _uuid;

  LocalGroupsRepository(
    this._db, {
    String? Function()? currentUserIdProvider,
    Uuid? uuid,
  })  : _currentUserIdProvider = currentUserIdProvider,
        _uuid = uuid ?? const Uuid();

  @override
  bool get lastLoadFromCache => false;

  String _resolveOwnerId() {
    final provided = _currentUserIdProvider?.call()?.trim();
    if (provided != null && provided.isNotEmpty) {
      return provided;
    }
    return defaultLocalUserId;
  }

  String _generateInviteCode() {
    const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    final rnd = Random.secure();
    return List.generate(6, (_) => chars[rnd.nextInt(chars.length)]).join();
  }

  String _formatDate(DateTime dt) {
    final y = dt.year.toString().padLeft(4, '0');
    final m = dt.month.toString().padLeft(2, '0');
    final d = dt.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  GroupModel _rowToModel(GroupRow row) {
    return GroupModel(
      id: row.id,
      name: row.name,
      creatorId: row.creatorId,
      inviteCode: row.inviteCode,
      createdAt: DateTime.tryParse(row.createdAt),
    );
  }

  @override
  Future<List<GroupModel>> getMyGroups() async {
    final rows = await (_db.select(_db.groups)
          ..orderBy([(t) => OrderingTerm.asc(t.createdAt)]))
        .get();
    return rows.map(_rowToModel).toList();
  }

  @override
  Future<GroupModel> createGroup({
    required String name,
    String? adminPlayerName,
  }) async {
    final now = DateTime.now().toUtc();
    final nowIso = now.toIso8601String();
    final ownerId = _resolveOwnerId();
    final trimmedName = name.trim();
    final trimmedAdminName = adminPlayerName?.trim();
    final effectiveAdminName =
        (trimmedAdminName != null && trimmedAdminName.isNotEmpty)
            ? trimmedAdminName
            : 'Administrador';

    return _db.transaction(() async {
      final groupId = _uuid.v4();
      final inviteCode = _generateInviteCode();

      // 1. Grupo
      await _db.into(_db.groups).insert(
            GroupsCompanion.insert(
              id: groupId,
              name: trimmedName,
              createdAt: nowIso,
              creatorId: Value(ownerId),
              inviteCode: Value(inviteCode),
            ),
          );

      // 2. Jogador dono (reutiliza se já existir para este ownerId)
      final existingPlayer = await (_db.select(_db.players)
            ..where((t) => t.creatorId.equals(ownerId))
            ..limit(1))
          .getSingleOrNull();

      final String adminPlayerId;
      if (existingPlayer != null) {
        adminPlayerId = existingPlayer.id;
      } else {
        adminPlayerId = _uuid.v4();
        await _db.into(_db.players).insert(
              PlayersCompanion.insert(
                id: adminPlayerId,
                name: effectiveAdminName,
                createdAt: nowIso,
                creatorId: Value(ownerId),
              ),
            );
      }

      // 3. Membro administrador em group_members
      await _db.into(_db.groupMembers).insert(
            GroupMembersCompanion.insert(
              id: _uuid.v4(),
              groupId: groupId,
              playerId: adminPlayerId,
              role: const Value(GroupMemberModel.roleAdmin),
              joinedAt: nowIso,
            ),
          );

      // 4. Temporada inicial em seasons
      await _db.into(_db.seasons).insert(
            SeasonsCompanion.insert(
              id: _uuid.v4(),
              groupId: groupId,
              name: 'Temporada 1',
              startDate: _formatDate(now),
              endDate: '${now.year.toString().padLeft(4, '0')}-12-31',
              isPreSeason: const Value(false),
              isActive: const Value(true),
            ),
          );

      final inserted = await (_db.select(_db.groups)
            ..where((t) => t.id.equals(groupId)))
          .getSingle();
      return _rowToModel(inserted);
    });
  }

  @override
  Future<GroupModel> updateGroup(GroupModel group) async {
    await (_db.update(_db.groups)..where((t) => t.id.equals(group.id))).write(
      GroupsCompanion(name: Value(group.name.trim())),
    );
    final updated = await (_db.select(_db.groups)
          ..where((t) => t.id.equals(group.id)))
        .getSingle();
    return _rowToModel(updated);
  }

  @override
  Future<GroupModel> updateGroupTeamStyles(
    String groupId, {
    required String left,
    required String right,
  }) {
    throw UnsupportedError('Uniforme do grupo é salvo apenas no app pessoal.');
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    await _db.transaction(() async {
      // Remove sessões antes das temporadas para evitar violação de FK
      // (sessions.season_id e seasons.parent_season_id não têm ON DELETE CASCADE).
      await (_db.delete(_db.sessions)
            ..where((t) => t.groupId.equals(groupId)))
          .go();
      await (_db.update(_db.seasons)..where((t) => t.groupId.equals(groupId)))
          .write(const SeasonsCompanion(parentSeasonId: Value(null)));
      await (_db.delete(_db.seasons)
            ..where((t) => t.groupId.equals(groupId)))
          .go();
      await (_db.delete(_db.groups)..where((t) => t.id.equals(groupId))).go();
    });
  }
}
