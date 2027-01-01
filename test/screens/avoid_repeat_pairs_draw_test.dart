import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/models/match_lineup_model.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/utils/constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _NoopOutbox implements MatchOutbox {
  final ValueNotifier<int> _pending = ValueNotifier(0);
  final ValueNotifier<int> _failed = ValueNotifier(0);
  final ValueNotifier<String?> _lastError = ValueNotifier(null);

  @override
  ValueListenable<int> get pending => _pending;
  @override
  ValueListenable<int> get failed => _failed;
  @override
  ValueListenable<String?> get lastError => _lastError;

  @override
  Future<void> enqueue(Map<String, dynamic> job) async {}
  @override
  Future<void> flush() async {}
  @override
  Future<void> refreshCounts() async {}
  @override
  Future<List<Map<String, dynamic>>> failedJobs() async => [];
  @override
  Future<void> retryFailed(String matchId) async {}
  @override
  Future<void> discardFailed(String matchId) async {}
  @override
  Future<void> removeByMatchId(String matchId) async {}
}

class _FakeMatchesRepo extends StubMatchesRepository {
  final List<MatchModel> groupMatches;

  _FakeMatchesRepo(this.groupMatches);

  @override
  Future<List<MatchModel>?> getCachedMatchesByGroup(String groupId) async =>
      groupMatches;

  @override
  Future<List<MatchModel>> getMatchesByGroup(String groupId) async =>
      groupMatches;
}

Map<String, dynamic> _player(String id, String name, {double overall = 70}) => {
      'id': id,
      'name': name,
      'group_id': 'g1',
      'overall': overall,
      'rating': 7.0,
    };

void main() {
  testWidgets(
      'MatchScreen: opção "Evitar duplas repetidas" começa desligada, pode ser ligada e separa dupla repetida',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details
          .exceptionAsString()
          .contains('RenderFlex overflowed')) {
        return;
      }
      prevOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = prevOnError);

    final present = [
      _player('p1', 'Ana'),
      _player('p2', 'Beto'),
      _player('p3', 'Caio'),
      _player('p4', 'Duda'),
      _player('p5', 'Eva'),
      _player('p6', 'Fael'),
    ];

    // Histórico fictício onde apenas a dupla Ana (p1) e Beto (p2) se repetiu
    // várias vezes (sem formar dois trios fixos empatados em penalidade).
    final recentMatches = [
      for (int i = 0; i < 4; i++)
        MatchModel(
          id: 'm$i',
          sessionId: 's$i',
          startTime: DateTime(2026, 12, 10 + i),
          lineups: [
            MatchLineupModel(matchId: 'm$i', playerId: 'p1', team: 'red'),
            MatchLineupModel(matchId: 'm$i', playerId: 'p2', team: 'red'),
            MatchLineupModel(matchId: 'm$i', playerId: 'p3', team: 'white'),
            MatchLineupModel(matchId: 'm$i', playerId: 'p4', team: 'white'),
          ],
        ),
    ];

    AppServices.instance = AppServices(
      features: AppFeatures.public(),
      groups: StubGroupsRepository(),
      members: StubMembershipRepository(),
      seasons: StubSeasonsRepository(),
      players: StubPlayersRepository(),
      playerAccounts: StubPlayerAccountRepository(),
      sessions: StubSessionsRepository(),
      matches: _FakeMatchesRepo(recentMatches),
      sessionArrivals: StubSessionArrivalsRepository(),
      actionLogs: StubActionLogsRepository(),
      auth: StubAuthService(),
      permissions: StubPermissionService(),
      outbox: _NoopOutbox(),
      matchHistory: StubMatchHistoryStore(),
      customBadges: StubCustomBadgesRepository(),
    );

    SharedPreferences.setMockInitialValues({
      'players_g1': jsonEncode(present),
      'present_players_s_now': jsonEncode(present),
      'team_red_s_now': jsonEncode([]),
      'team_white_s_now': jsonEncode([]),
      'score_red_s_now': 0,
      'score_white_s_now': 0,
      'match_events_s_now': jsonEncode([]),
      'is_overtime_s_now': false,
      'seconds_played_s_now': 0,
      'is_running_s_now': false,
      'red_streak_s_now': 0,
      'white_streak_s_now': 0,
      'show_tactical_pitch': false,
      'confirm_timer_enabled': false,
      'require_gk': kDefaultRequireGk,
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada Teste',
          tournamentId: 's_now',
          totalPlayers: 3,
          groupId: 'g1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Abre o menu "+" -> "Sorteio Nivelado".
    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Sorteio Nivelado'));
    await tester.pumpAndSettle();

    // Confirma que a opção existe e começa DESLIGADA.
    final switchFinder = find.widgetWithText(
      SwitchListTile,
      'Evitar duplas repetidas',
    );
    expect(switchFinder, findsOneWidget);
    expect(tester.widget<SwitchListTile>(switchFinder).value, isFalse);

    // Liga "Evitar duplas repetidas".
    await tester.tap(switchFinder);
    await tester.pumpAndSettle();
    expect(tester.widget<SwitchListTile>(switchFinder).value, isTrue);

    // Dispara o sorteio dos 6 primeiros.
    await tester.tap(find.text('Sortear os 6 primeiros'));
    await tester.pumpAndSettle();

    expect(find.text('Sugestões de times'), findsOneWidget);
    expect(find.textContaining('Opção 1'), findsOneWidget);

    // Aplica a Opção 1 (menor penalidade de duplas repetidas).
    await tester.tap(find.text('Usar esta').first);
    await tester.pumpAndSettle();

    // Confirma que os times foram gravados em SharedPreferences e que Ana (p1)
    // e Beto (p2) não ficaram juntos no mesmo time.
    final prefs = await SharedPreferences.getInstance();
    final redIds = (jsonDecode(prefs.getString('team_red_s_now')!) as List)
        .map((e) => e['id'].toString())
        .toSet();
    final whiteIds = (jsonDecode(prefs.getString('team_white_s_now')!) as List)
        .map((e) => e['id'].toString())
        .toSet();

    expect(redIds.length, 3);
    expect(whiteIds.length, 3);
    final anaAndBetoTogether =
        (redIds.contains('p1') && redIds.contains('p2')) ||
            (whiteIds.contains('p1') && whiteIds.contains('p2'));
    expect(anaAndBetoTogether, isFalse);
  });
}
