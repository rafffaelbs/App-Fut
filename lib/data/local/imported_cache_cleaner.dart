import 'package:shared_preferences/shared_preferences.dart';

/// Prefixos de chaves de cache no [SharedPreferences] que devem ser apagados
/// após importar um arquivo `.db` no app público.
const List<String> importedCachePrefixes = <String>[
  'players_',
  'ratings_snapshot_at_',
  'cache:',
];

/// Apaga do [SharedPreferences] apenas chaves de cache/snapshot de elenco
/// (`players_*`, `ratings_snapshot_at_*` e `cache:*`), preservando todas as
/// outras chaves (como `pending_matches_v1`, `present_players_*`,
/// `show_radar_chart`, `avatar_style_*`, etc.).
Future<void> clearImportedCaches({SharedPreferences? prefs}) async {
  final instance = prefs ?? await SharedPreferences.getInstance();
  final keysToRemove = instance
      .getKeys()
      .where((key) => importedCachePrefixes.any(key.startsWith))
      .toList();

  for (final key in keysToRemove) {
    await instance.remove(key);
  }
}
