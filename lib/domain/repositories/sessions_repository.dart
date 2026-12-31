import '../../models/session_model.dart';

abstract class SessionsRepository {
  Future<SessionModel?> getCachedSession(String sessionId);

  /// Lê imediatamente o cache local das peladas do grupo (sem rede), ou `null`
  /// quando não há cache disponível.
  Future<List<SessionModel>?> getCachedSessionsByGroup(String groupId);

  Future<SessionModel?> getSessionById(String sessionId);

  Future<List<SessionModel>> getSessionsByGroup(String groupId);

  Future<SessionModel> createSession(SessionModel session);

  Future<SessionModel> updateSession(SessionModel session);

  Future<void> updateRuntimeState(
    String sessionId, {
    bool? isRunning,
    int? secondsPlayed,
    int? scoreRed,
    int? scoreWhite,
    int? redStreak,
    int? whiteStreak,
    bool? isOvertime,
    DateTime? startedAt,
    String? status,
  });

  Future<void> deleteSession(String sessionId);

  Future<Map<String, dynamic>?> getRuntimeState(String sessionId);

  /// Grava o estado extra da pelada em andamento (`sessions.live_extras`)
  /// em chamada separada de [updateRuntimeState], para que uma coluna ausente
  /// nunca faça o estado principal falhar.
  Future<void> updateLiveExtras(
    String sessionId,
    Map<String, dynamic> liveExtras,
  );

  /// Lê `sessions.live_extras` em consulta separada de [getRuntimeState].
  Future<Map<String, dynamic>?> getLiveExtras(String sessionId);
}
