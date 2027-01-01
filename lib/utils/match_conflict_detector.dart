/// Regras puras para detectar partidas repetidas (SH6 2.2) e controle de
/// anotador único (SH6 2.1).
class MatchConflictDetector {
  const MatchConflictDetector._();

  /// Duração mínima (em segundos) para considerar uma partida na checagem de
  /// cruzamento de horário.
  static const int minDurationSeconds = 60;

  /// Percentual mínimo de jogadores em comum sobre a maior escalação.
  static const double minPlayerOverlap = 0.70;

  /// Tempo máximo (3 horas) para considerar outro aparelho como anotador ativo.
  static const Duration editorActiveWindow = Duration(hours: 3);

  /// Verifica se duas partidas se cruzam no horário (ambas com > 60s) E têm
  /// pelo menos 70% dos jogadores em comum (sobre a maior escalação).
  static bool isDuplicateMatch({
    required DateTime? startA,
    required int durationSecondsA,
    required Set<String> playerIdsA,
    required DateTime? startB,
    required int durationSecondsB,
    required Set<String> playerIdsB,
  }) {
    if (startA == null || startB == null) return false;
    if (durationSecondsA <= minDurationSeconds ||
        durationSecondsB <= minDurationSeconds) {
      return false;
    }

    final endA = startA.add(Duration(seconds: durationSecondsA));
    final endB = startB.add(Duration(seconds: durationSecondsB));
    final overlaps = startA.isBefore(endB) && startB.isBefore(endA);
    if (!overlaps) return false;

    final maxLen =
        playerIdsA.length >= playerIdsB.length ? playerIdsA.length : playerIdsB.length;
    if (maxLen == 0) return false;

    final common = playerIdsA.intersection(playerIdsB).length;
    return (common / maxLen) >= minPlayerOverlap;
  }

  /// Verifica se o editor registrado em `live_extras['editor']` pertence a
  /// outro aparelho e ainda está dentro da janela ativa (< 3 horas).
  static ({String deviceId, String name, DateTime at})? activeOtherEditor(
    Map<String, dynamic>? liveExtras, {
    required String myDeviceId,
    DateTime? now,
  }) {
    if (liveExtras == null) return null;
    final raw = liveExtras['editor'];
    if (raw is! Map) return null;
    final deviceId = raw['device_id']?.toString().trim() ?? '';
    if (deviceId.isEmpty || deviceId == myDeviceId) return null;
    final atRaw = raw['at']?.toString();
    final at = atRaw != null ? DateTime.tryParse(atRaw)?.toUtc() : null;
    if (at == null) return null;

    final current = (now ?? DateTime.now()).toUtc();
    if (current.difference(at) >= editorActiveWindow) {
      return null;
    }
    final name = (raw['name']?.toString().trim().isNotEmpty ?? false)
        ? raw['name'].toString().trim()
        : 'Outro admin';
    return (deviceId: deviceId, name: name, at: at);
  }
}
