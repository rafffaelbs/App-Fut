import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../domain/repositories/membership_repository.dart';
import '../../../domain/repositories/player_account_repository.dart';
import '../../../models/group_member_model.dart';
import '../../../models/group_model.dart';
import '../../../models/player_model.dart';
import '../group_members_repository.dart';
import '../players_repository.dart';
import 'readonly_services.dart';
import 'snapshot_source.dart';
import 'token_membership_repository.dart';

/// Repositório híbrido para o site:
/// - Leitura de membros continua 100% pelo snapshot do token.
/// - Quando a pessoa faz login no site, permite consultar o próprio vínculo
///   (`getMyMembership`), buscar grupo por código (`findGroupByCode`) e pedir
///   entrada (`requestToJoin`).
/// - Todas as ações de administração continuam bloqueadas (`UnsupportedError`).
class WebReadonlyMembershipRepository implements MembershipRepository {
  final TokenMembershipRepository _tokenRepo;
  final SupabaseClient? _client;
  final SupabaseGroupMembersRepository? _authRepo;

  WebReadonlyMembershipRepository({
    required SnapshotSource source,
    SupabaseClient? client,
  })  : _tokenRepo = TokenMembershipRepository(source),
        _client = client,
        _authRepo = client == null
            ? null
            : SupabaseGroupMembersRepository(
                client: client,
                permissions: const ReadonlyPermissionService(),
              );

  bool get _isSignedIn => _client?.auth.currentSession != null;

  @override
  Future<List<GroupMemberModel>> getMembers(String groupId) =>
      _tokenRepo.getMembers(groupId);

  @override
  Future<GroupMemberModel?> getMyMembership(String groupId) async {
    final repo = _authRepo;
    if (!_isSignedIn || repo == null) return null;
    try {
      return await repo.getMyMembership(groupId);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<GroupModel?> findGroupByCode(String code) {
    final repo = _authRepo;
    if (!_isSignedIn || repo == null) {
      throw UnsupportedError('Entre na sua conta para usar um código de convite.');
    }
    return repo.findGroupByCode(code);
  }

  @override
  Future<void> requestToJoin({
    required String inviteCode,
    required String desiredName,
  }) {
    final repo = _authRepo;
    if (!_isSignedIn || repo == null) {
      throw UnsupportedError('Entre na sua conta para solicitar entrada.');
    }
    return repo.requestToJoin(
      inviteCode: inviteCode,
      desiredName: desiredName,
    );
  }

  @override
  Future<void> promoteToAdmin({
    required String groupId,
    required String playerId,
  }) =>
      _tokenRepo.promoteToAdmin(groupId: groupId, playerId: playerId);

  @override
  Future<void> demoteToMember({
    required String groupId,
    required String playerId,
  }) =>
      _tokenRepo.demoteToMember(groupId: groupId, playerId: playerId);

  @override
  Future<List<Map<String, dynamic>>> listPendingRequests(String groupId) =>
      _tokenRepo.listPendingRequests(groupId);

  @override
  Future<void> approveRequest(String requestId, {String? existingPlayerId}) =>
      _tokenRepo.approveRequest(requestId, existingPlayerId: existingPlayerId);

  @override
  Future<void> rejectRequest(String requestId) =>
      _tokenRepo.rejectRequest(requestId);
}

/// Conta do jogador no site: quando logado, vincula perfis fantasma pelo e-mail
/// e consulta os jogadores da própria conta (para Retrospectiva opção A).
class WebReadonlyPlayerAccountRepository implements PlayerAccountRepository {
  final SupabaseClient? _client;
  final SupabasePlayersRepository? _playersRepo;

  WebReadonlyPlayerAccountRepository({SupabaseClient? client})
      : _client = client,
        _playersRepo = client == null
            ? null
            : SupabasePlayersRepository(
                client: client,
                permissions: const ReadonlyPermissionService(),
              );

  bool get _isSignedIn => _client?.auth.currentSession != null;

  @override
  Future<List<PlayerModel>> claimGhostProfiles() async {
    final repo = _playersRepo;
    if (!_isSignedIn || repo == null) return const [];
    try {
      return await repo.claimGhostProfiles();
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<PlayerModel>> getMyPlayers() async {
    final repo = _playersRepo;
    if (!_isSignedIn || repo == null) return const [];
    try {
      return await repo.getMyPlayers();
    } catch (_) {
      return const [];
    }
  }
}
