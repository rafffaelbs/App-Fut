import '../domain/repositories/matches_repository.dart';
import '../domain/services/match_outbox.dart';
import '../models/match_model.dart';

/// Estado de uma partida com erro permanente (`status == 'failed'`) no servidor
/// ao tentar descartá-la (T-B5b).
enum PartialMatchServerState {
  /// Existe no servidor, mas faltam escalações ou lances em relação ao item da fila.
  incomplete,

  /// Existe no servidor com escalações e lances completos.
  complete,

  /// Não existe no servidor.
  notFound,

  /// Não foi possível consultar o servidor (sem internet ou erro).
  checkFailed,
}

/// Lógica de descarte seguro de partidas com erro permanente na fila (T-B5b).
///
/// Garante que:
/// - Partidas pela metade no servidor são apagadas (`deleteMatch`) antes de sair da fila;
/// - Partidas completas são mantidas no servidor e só removidas da fila;
/// - Sem internet ou se `deleteMatch` falhar, nunca remove da fila calado.
class PartialMatchDiscardHelper {
  const PartialMatchDiscardHelper._();

  static Future<PartialMatchServerState> inspectFailedJob(
    Map<String, dynamic> job,
    MatchesRepository matchesRepo,
  ) async {
    final matchId = job['match_id']?.toString() ?? '';
    final matchMap = job['match'] is Map
        ? Map<String, dynamic>.from(job['match'] as Map)
        : const <String, dynamic>{};
    final sessionId = matchMap['session_id']?.toString() ?? '';
    if (matchId.isEmpty || sessionId.isEmpty) {
      return PartialMatchServerState.notFound;
    }

    final expectedLineups =
        job['lineups'] is List ? (job['lineups'] as List).length : 0;
    final expectedEvents =
        job['events'] is List ? (job['events'] as List).length : 0;

    try {
      final matches = await matchesRepo
          .getMatchesBySessionFromServer(sessionId)
          .timeout(const Duration(seconds: 10));
      MatchModel? remote;
      for (final m in matches) {
        if (m.id == matchId) {
          remote = m;
          break;
        }
      }
      if (remote == null) return PartialMatchServerState.notFound;

      final isIncomplete = remote.lineups.length < expectedLineups ||
          remote.events.length < expectedEvents;
      return isIncomplete
          ? PartialMatchServerState.incomplete
          : PartialMatchServerState.complete;
    } catch (_) {
      return PartialMatchServerState.checkFailed;
    }
  }

  /// Executa o descarte conforme o estado no servidor.
  ///
  /// Retorna `true` se o item foi removido da fila; `false` se a consulta
  /// falhou e `forceLocalOnly` era `false` (não remove calado).
  static Future<bool> discardFailedJob({
    required Map<String, dynamic> job,
    required MatchesRepository matchesRepo,
    required MatchOutbox outbox,
    bool forceLocalOnly = false,
  }) async {
    final matchId = job['match_id']?.toString() ?? '';
    if (matchId.isEmpty) return false;

    if (forceLocalOnly) {
      await outbox.discardFailed(matchId);
      return true;
    }

    final state = await inspectFailedJob(job, matchesRepo);
    switch (state) {
      case PartialMatchServerState.incomplete:
        await matchesRepo.deleteMatch(matchId);
        await outbox.discardFailed(matchId);
        return true;
      case PartialMatchServerState.complete:
      case PartialMatchServerState.notFound:
        await outbox.discardFailed(matchId);
        return true;
      case PartialMatchServerState.checkFailed:
        return false;
    }
  }
}
