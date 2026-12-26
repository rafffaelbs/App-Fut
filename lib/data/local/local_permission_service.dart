import '../../domain/services/permission_service.dart';

/// Implementação local de [PermissionService] para o app público offline.
///
/// O dono do aparelho sempre é administrador do grupo local.
class LocalPermissionService implements PermissionService {
  const LocalPermissionService();

  @override
  Future<bool> isAdmin(String groupId) async => true;

  @override
  Future<void> requireAdmin(String groupId, [String? message]) async {}
}
