import '../models/player_model.dart';
import '../models/session_model.dart';

/// Detecção de possíveis cadastros repetidos (SH6 2.4).
/// Apenas aviso e listagem — nunca junta cadastros nem move histórico.
class DuplicateDetector {
  const DuplicateDetector._();

  /// Normaliza texto removendo acentos, espaços extras e maiúsculas.
  static String normalizeName(String input) {
    var s = input.trim().toLowerCase();
    const replacements = {
      'á': 'a', 'à': 'a', 'â': 'a', 'ã': 'a', 'ä': 'a',
      'é': 'e', 'è': 'e', 'ê': 'e', 'ë': 'e',
      'í': 'i', 'ì': 'i', 'î': 'i', 'ï': 'i',
      'ó': 'o', 'ò': 'o', 'ô': 'o', 'õ': 'o', 'ö': 'o',
      'ú': 'u', 'ù': 'u', 'û': 'u', 'ü': 'u',
      'ç': 'c', 'ñ': 'n',
    };
    replacements.forEach((k, v) => s = s.replaceAll(k, v));
    return s.replaceAll(RegExp(r'\s+'), ' ');
  }

  /// Retorna o primeiro jogador existente com o mesmo nome normalizado (ou null).
  static PlayerModel? findDuplicatePlayerName(
    String candidateName,
    List<PlayerModel> existingPlayers, {
    String? ignorePlayerId,
  }) {
    final norm = normalizeName(candidateName);
    if (norm.isEmpty) return null;
    for (final p in existingPlayers) {
      if (ignorePlayerId != null && p.id == ignorePlayerId) continue;
      if (normalizeName(p.name) == norm) return p;
    }
    return null;
  }

  /// Retorna a primeira pelada existente na mesma data (dia/mês/ano), ou null.
  static SessionModel? findDuplicateSessionDate(
    DateTime candidateDate,
    List<SessionModel> existingSessions, {
    String? ignoreSessionId,
  }) {
    for (final s in existingSessions) {
      if (ignoreSessionId != null && s.id == ignoreSessionId) continue;
      if (s.sessionDate.year == candidateDate.year &&
          s.sessionDate.month == candidateDate.month &&
          s.sessionDate.day == candidateDate.day) {
        return s;
      }
    }
    return null;
  }

  /// Agrupa jogadores com o mesmo nome normalizado (somente grupos com >= 2).
  static List<List<PlayerModel>> groupDuplicatePlayers(
    List<PlayerModel> players,
  ) {
    final map = <String, List<PlayerModel>>{};
    for (final p in players) {
      final key = normalizeName(p.name);
      if (key.isEmpty) continue;
      map.putIfAbsent(key, () => []).add(p);
    }
    return map.values.where((list) => list.length > 1).toList();
  }

  /// Agrupa peladas na mesma data (somente datas com >= 2).
  static List<List<SessionModel>> groupDuplicateSessions(
    List<SessionModel> sessions,
  ) {
    final map = <String, List<SessionModel>>{};
    for (final s in sessions) {
      final key =
          '${s.sessionDate.year}-${s.sessionDate.month.toString().padLeft(2, '0')}-${s.sessionDate.day.toString().padLeft(2, '0')}';
      map.putIfAbsent(key, () => []).add(s);
    }
    return map.values.where((list) => list.length > 1).toList();
  }
}
