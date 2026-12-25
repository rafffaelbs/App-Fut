import 'package:drift/drift.dart';

import '../../domain/repositories/membership_repository.dart';
import '../../domain/repositories/players_repository.dart';
import '../../models/group_member_model.dart';
import '../../models/group_model.dart';
import '../../models/player_model.dart';
import 'app_database.dart';
import 'local_auth_service.dart';
import 'local_players_repository.dart';

/// Implementação local (SQLite/drift) de [MembershipRepository] para o app
/// público offline ("Pelada Raiz").
///
/// Como o app público é monousuário (o dono do aparelho é sempre admin),
/// consultas de membros e vínculo próprio leem do SQLite local, enquanto
/// operações multiusuário (convites, pedidos, promoção/rebaixamento) lançam
/// [UnsupportedError].
class LocalMembershipRepository implements MembershipRepository {
  LocalMembershipRepository(
    this._db, {
    PlayersRepository? playersRepository,
    String? Function()? currentUserIdProvider,
  })  : _playersRepository = playersRepository ?? LocalPlayersRepository(_db),
        _currentUserIdProvider = currentUserIdProvider;

  final AppDatabase _db;
  final PlayersRepository _playersRepository;
  final String? Function()? _currentUserIdProvider;

  String _resolveOwnerId() {
    final provided = _currentUserIdProvider?.call()?.trim();
    if (provided != null && provided.isNotEmpty) {
      return provided;
    }
    return LocalAuthService.localOwnerId;
  }

  @override
  Future<List<GroupMemberModel>> getMembers(String groupId) async {
    final memberRows = await (_db.select(_db.groupMembers)
          ..where((t) => t.groupId.equals(groupId))
          ..orderBy([(t) => OrderingTerm.asc(t.joinedAt)]))
        .get();

    if (memberRows.isEmpty) {
      return const [];
    }

    final players = await _playersRepository.getPlayersByGroup(groupId);
    final Map<String, PlayerModel> playersById = {
      for (final p in players) p.id: p,
    };

    return memberRows
        .map(
          (row) => GroupMemberModel(
            id: row.id,
            groupId: row.groupId,
            playerId: row.playerId,
            role: row.role,
            joinedAt: DateTime.tryParse(row.joinedAt),
            player: playersById[row.playerId],
          ),
        )
        .toList();
  }

  @override
  Future<GroupMemberModel?> getMyMembership(String groupId) async {
    final ownerId = _resolveOwnerId();
    final members = await getMembers(groupId);

    for (final member in members) {
      if (member.player?.creatorId == ownerId) {
        return member.isAdmin
            ? member
            : member.copyWith(role: GroupMemberModel.roleAdmin);
      }
    }

    for (final member in members) {
      if (member.isAdmin) {
        return member;
      }
    }

    return GroupMemberModel(
      id: 'local-$groupId',
      groupId: groupId,
      playerId: ownerId,
      role: GroupMemberModel.roleAdmin,
    );
  }

  @override
  Future<void> promoteToAdmin({
    required String groupId,
    required String playerId,
  }) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }

  @override
  Future<void> demoteToMember({
    required String groupId,
    required String playerId,
  }) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }

  @override
  Future<GroupModel?> findGroupByCode(String code) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }

  @override
  Future<void> requestToJoin({
    required String inviteCode,
    required String desiredName,
  }) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }

  @override
  Future<List<Map<String, dynamic>>> listPendingRequests(String groupId) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }

  @override
  Future<void> approveRequest(String requestId, {String? existingPlayerId}) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }

  @override
  Future<void> rejectRequest(String requestId) {
    throw UnsupportedError('Operação indisponível no modo offline');
  }
}
