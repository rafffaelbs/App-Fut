import 'package:app_do_fut/data/local/imported_cache_cleaner.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('clearImportedCaches', () {
    test('apaga somente chaves players_*, ratings_snapshot_at_* e cache:* preservando todas as outras', () async {
      SharedPreferences.setMockInitialValues({
        // Devem ser apagadas
        'players_g1': '[{"id":"p1"}]',
        'players_g2': '[]',
        'ratings_snapshot_at_g1': '2026-12-24T10:00:00Z',
        'ratings_snapshot_at_g2': '2026-12-24T11:00:00Z',
        'cache:groups:my:u1': '[]',
        'cache:players:group:g1': '[]',
        'cache:matches:session:s1': '[]',

        // Devem ser preservadas
        'pending_matches_v1': '[{"match_id":"m1"}]',
        'present_players_s1': '["p1"]',
        'team_red_s1': '["p1"]',
        'team_white_s1': '["p2"]',
        'score_red_s1': 2,
        'score_white_s1': 1,
        'show_radar_chart': true,
        'confirm_timer_enabled': false,
        'avatar_style_ranking': 'halo',
        'avatar_style_dashboard': 'background',
        'custom_badges_g1': '[]',
        'match_history_s1': '[]',
        'admin_cache_v1:u1:g1': true,
        'last_seen_notif_g1_p1': '2026-12-24T10:00:00Z',
        'not_players_prefix': 'keep',
        'my_cache:key': 'keep',
      });

      await clearImportedCaches();

      final prefs = await SharedPreferences.getInstance();

      // Chaves de cache apagadas
      expect(prefs.containsKey('players_g1'), isFalse);
      expect(prefs.containsKey('players_g2'), isFalse);
      expect(prefs.containsKey('ratings_snapshot_at_g1'), isFalse);
      expect(prefs.containsKey('ratings_snapshot_at_g2'), isFalse);
      expect(prefs.containsKey('cache:groups:my:u1'), isFalse);
      expect(prefs.containsKey('cache:players:group:g1'), isFalse);
      expect(prefs.containsKey('cache:matches:session:s1'), isFalse);

      // Todas as outras chaves intactas
      expect(prefs.getString('pending_matches_v1'), equals('[{"match_id":"m1"}]'));
      expect(prefs.getString('present_players_s1'), equals('["p1"]'));
      expect(prefs.getString('team_red_s1'), equals('["p1"]'));
      expect(prefs.getString('team_white_s1'), equals('["p2"]'));
      expect(prefs.getInt('score_red_s1'), equals(2));
      expect(prefs.getInt('score_white_s1'), equals(1));
      expect(prefs.getBool('show_radar_chart'), isTrue);
      expect(prefs.getBool('confirm_timer_enabled'), isFalse);
      expect(prefs.getString('avatar_style_ranking'), equals('halo'));
      expect(prefs.getString('avatar_style_dashboard'), equals('background'));
      expect(prefs.getString('custom_badges_g1'), equals('[]'));
      expect(prefs.getString('match_history_s1'), equals('[]'));
      expect(prefs.getBool('admin_cache_v1:u1:g1'), isTrue);
      expect(prefs.getString('last_seen_notif_g1_p1'), equals('2026-12-24T10:00:00Z'));
      expect(prefs.getString('not_players_prefix'), equals('keep'));
      expect(prefs.getString('my_cache:key'), equals('keep'));
    });

    test('aceita instância de SharedPreferences injetada explicitamente', () async {
      SharedPreferences.setMockInitialValues({
        'players_group_x': '[]',
        'show_radar_chart': true,
      });
      final prefs = await SharedPreferences.getInstance();

      await clearImportedCaches(prefs: prefs);

      expect(prefs.containsKey('players_group_x'), isFalse);
      expect(prefs.getBool('show_radar_chart'), isTrue);
    });
  });
}
