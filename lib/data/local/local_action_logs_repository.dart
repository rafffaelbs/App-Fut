import '../../domain/repositories/action_logs_repository.dart';

/// Implementação local de [ActionLogsRepository] para o app público offline.
///
/// Auditoria de ações administrativas não existe no modo offline local.
class LocalActionLogsRepository implements ActionLogsRepository {
  const LocalActionLogsRepository();

  @override
  Future<void> log({
    required String groupId,
    required String action,
    String? targetPlayerId,
    Map<String, dynamic> details = const {},
  }) async {}
}
