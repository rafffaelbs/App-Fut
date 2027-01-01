import '../../models/match_event_model.dart';
import '../../models/match_lineup_model.dart';
import '../../models/match_model.dart';

abstract class MatchesRepository {
  /// Indica se a última chamada a [getMatchesBySession] precisou recorrer ao
  /// cache local por indisponibilidade de rede.
  bool get lastLoadFromCache;

  /// Lê imediatamente o cache local das partidas da pelada (sem rede), ou
  /// `null` quando não há cache disponível.
  Future<List<MatchModel>?> getCachedMatchesBySession(String sessionId);

  Future<List<MatchModel>> getMatchesBySession(String sessionId);

  /// Consulta as partidas da pelada diretamente no servidor, SEM ler cache nem
  /// mesclar partidas pendentes locais. Lança erro se não houver rede.
  Future<List<MatchModel>> getMatchesBySessionFromServer(String sessionId) =>
      getMatchesBySession(sessionId);

  /// Lê imediatamente o cache local das partidas do grupo (sem rede), ou `null`
  /// quando não há cache disponível.
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId);

  Future<List<MatchModel>> getMatchesByGroup(String groupId);

  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  });

  Future<MatchModel> updatePartialMatch({
    required String matchId,
    required int teamAScore,
    required int teamBScore,
    required List<MatchEventModel> events,

    /// Escalação completa da partida (quem jogou, time e goleiro). `null` =
    /// não mexe na escalação.
    List<MatchLineupModel>? lineups,
  });

  Future<void> deleteMatch(String matchId);
}
