import 'package:shared_preferences/shared_preferences.dart';

/// Configuração local da fila de coringas (SH11) para uma pelada específica.
class CoringaConfig {
  final bool enabled;
  final int maxPerTeam;

  const CoringaConfig({
    this.enabled = false,
    int maxPerTeam = 1,
  }) : maxPerTeam = maxPerTeam < 1 ? 1 : maxPerTeam;

  static const CoringaConfig disabled = CoringaConfig();

  CoringaConfig copyWith({
    bool? enabled,
    int? maxPerTeam,
  }) {
    return CoringaConfig(
      enabled: enabled ?? this.enabled,
      maxPerTeam: maxPerTeam ?? this.maxPerTeam,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is CoringaConfig &&
        other.enabled == enabled &&
        other.maxPerTeam == maxPerTeam;
  }

  @override
  int get hashCode => Object.hash(enabled, maxPerTeam);

  @override
  String toString() =>
      'CoringaConfig(enabled: $enabled, maxPerTeam: $maxPerTeam)';
}

/// Armazena por pelada em [SharedPreferences] (chaves novas, sem renomear
/// nenhuma chave existente) se o modo coringa está ativo e o máximo por time.
class CoringaConfigStore {
  CoringaConfigStore._();

  static const String enabledKeyPrefix = 'coringa_enabled_';
  static const String maxPerTeamKeyPrefix = 'coringa_max_per_team_';

  static String enabledKey(String sessionId) => '$enabledKeyPrefix$sessionId';

  static String maxPerTeamKey(String sessionId) =>
      '$maxPerTeamKeyPrefix$sessionId';

  static CoringaConfig read(SharedPreferences prefs, String sessionId) {
    final enabled = prefs.getBool(enabledKey(sessionId)) ?? false;
    final rawMax = prefs.getInt(maxPerTeamKey(sessionId)) ?? 1;
    return CoringaConfig(enabled: enabled, maxPerTeam: rawMax < 1 ? 1 : rawMax);
  }

  static Future<CoringaConfig> load(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    return read(prefs, sessionId);
  }

  static Future<void> write(
    SharedPreferences prefs,
    String sessionId,
    CoringaConfig config,
  ) async {
    await prefs.setBool(enabledKey(sessionId), config.enabled);
    await prefs.setInt(
      maxPerTeamKey(sessionId),
      config.maxPerTeam < 1 ? 1 : config.maxPerTeam,
    );
  }

  static Future<void> save(String sessionId, CoringaConfig config) async {
    final prefs = await SharedPreferences.getInstance();
    await write(prefs, sessionId, config);
  }

  static Future<void> clear(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(enabledKey(sessionId));
    await prefs.remove(maxPerTeamKey(sessionId));
  }
}
