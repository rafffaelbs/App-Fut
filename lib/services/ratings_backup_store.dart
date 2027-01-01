import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_model.dart';

/// Backup local das notas da comunidade antes de aplicar uma importação CSV.
///
/// Usa uma chave própria (`ratings_backup_v1_<groupId>`), sem alterar nenhuma
/// chave existente de `SharedPreferences`.
class RatingsBackupStore {
  const RatingsBackupStore._();

  static String keyForGroup(String groupId) => 'ratings_backup_v1_$groupId';

  static Future<void> saveBackup(
    String groupId,
    List<PlayerModel> players, {
    DateTime? savedAt,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = {
      'version': 1,
      'group_id': groupId,
      'saved_at': (savedAt ?? DateTime.now()).toUtc().toIso8601String(),
      'players': [
        for (final p in players)
          {
            'id': p.id,
            'name': p.name,
            'community_pac': p.communityPac,
            'community_sho': p.communitySho,
            'community_pas': p.communityPas,
            'community_dri': p.communityDri,
            'community_def': p.communityDef,
            'community_phy': p.communityPhy,
            'community_rating_override': p.communityRatingOverride,
          },
      ],
    };
    await prefs.setString(keyForGroup(groupId), jsonEncode(payload));
  }

  static Future<Map<String, dynamic>?> readBackup(String groupId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(keyForGroup(groupId));
    if (raw == null || raw.isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
      return null;
    } catch (_) {
      return null;
    }
  }
}
