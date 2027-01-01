import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/repositories/match_history_store.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _CapturingMatchOutbox implements MatchOutbox {
  final List<String> orderLog;
  final List<Map<String, dynamic>> enqueuedJobs = [];
  final ValueNotifier<int> _pending = ValueNotifier(0);
  final ValueNotifier<int> _failed = ValueNotifier(0);
  final ValueNotifier<String?> _lastError = ValueNotifier(null);

  _CapturingMatchOutbox(this.orderLog);

  @override
  ValueListenable<int> get pending => _pending;
  @override
  ValueListenable<int> get failed => _failed;
  @override
  ValueListenable<String?> get lastError => _lastError;

  @override
  Future<void> enqueue(Map<String, dynamic> job) async {
    orderLog.add('outbox_enqueue');
    enqueuedJobs.add(job);
    _pending.value = enqueuedJobs.length;
  }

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

class _CapturingMatchHistoryStore implements MatchHistoryStore {
  final List<String> orderLog;
  final List<Map<String, dynamic>> records = [];
  final List<String> sessionIds = [];

  _CapturingMatchHistoryStore(this.orderLog);

  @override
  Future<void> appendToSession(
    String sessionId,
    Map<String, dynamic> record,
  ) async {
    orderLog.add('history_append');
    sessionIds.add(sessionId);
    records.add(record);
  }

  @override
  Future<bool> hasSession(String sessionId) async => false;

  @override
  Future<List<Map<String, dynamic>>> readSession(String sessionId) async => [];

  @override
  Future<void> removeFromSession(String sessionId, String matchId) async {}
}

void main() {
  testWidgets(
      'MatchScreen._finishMatch envia job completo para outbox e matchRecord para historico',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // Ignora apenas o overflow vertical conhecido da fonte Ahem no MatchScoreboard.
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details
          .exceptionAsString()
          .contains('RenderFlex overflowed by 23 pixels')) {
        return;
      }
      prevOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = prevOnError);

    const sessionId = 'session-finish-1';
    const groupId = 'group-finish-1';
    final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.5};
    final p2 = {'id': 'p2', 'name': 'Bob', 'rating': 7.0};
    final p3 = {'id': 'p3', 'name': 'Carlos', 'rating': 7.2};
    final p4 = {'id': 'p4', 'name': 'Daniel', 'rating': 6.8};
    final gkR = {'id': 'gkR', 'name': 'GK Red', 'rating': 7.0};
    final gkW = {'id': 'gkW', 'name': 'GK White', 'rating': 7.0};

    final events = [
      {
        'type': 'goal',
        'player': 'Alice',
        'playerId': 'p1',
        'assist': 'Bob',
        'assistId': 'p2',
        'team': 'Vermelho',
        'time': '01:30',
      },
      {
        'type': 'own_goal',
        'player': 'Carlos',
        'playerId': 'p3',
        'team': 'Branco',
        'time': '03:00',
      },
    ];

    final startTs =
        DateTime.now().subtract(const Duration(seconds: 300)).toIso8601String();
    SharedPreferences.setMockInitialValues({
      'players_$groupId': jsonEncode([p1, p2, p3, p4, gkR, gkW]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4, gkR, gkW]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 2,
      'score_white_$sessionId': 1,
      'match_events_$sessionId': jsonEncode(events),
      'is_overtime_$sessionId': false,
      'seconds_played_$sessionId': 0,
      'is_running_$sessionId': true,
      'start_timestamp_$sessionId': startTs,
      'red_streak_$sessionId': 0,
      'white_streak_$sessionId': 0,
      'active_gk_red_$sessionId': jsonEncode(gkR),
      'active_gk_white_$sessionId': jsonEncode(gkW),
      'first_gk_red_$sessionId': jsonEncode(gkR),
      'first_gk_white_$sessionId': jsonEncode(gkW),
      'confirm_timer_enabled': false,
    });

    final orderLog = <String>[];
    final outbox = _CapturingMatchOutbox(orderLog);
    final history = _CapturingMatchHistoryStore(orderLog);
    AppServices.instance = AppServices(
      features: AppFeatures.public(),
      groups: StubGroupsRepository(),
      members: StubMembershipRepository(),
      seasons: StubSeasonsRepository(),
      players: StubPlayersRepository(),
      playerAccounts: StubPlayerAccountRepository(),
      sessions: StubSessionsRepository(),
      matches: StubMatchesRepository(),
      sessionArrivals: StubSessionArrivalsRepository(),
      actionLogs: StubActionLogsRepository(),
      auth: StubAuthService(),
      permissions: StubPermissionService(),
      outbox: outbox,
      matchHistory: history,
      customBadges: StubCustomBadgesRepository(),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada Fim',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Toca em Stop -> "Ver Súmula" -> "Encerrar Partida".
    await tester.tap(find.byIcon(Icons.stop));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Ver Súmula'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    await tester.tap(find.text('Encerrar Partida'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    // 1) Ordem preservada: outbox antes de histórico local.
    expect(orderLog, ['outbox_enqueue', 'history_append']);

    // 2) Job enviado para a fila MatchOutbox.
    expect(outbox.enqueuedJobs.length, 1);
    final job = outbox.enqueuedJobs.single;
    final match = job['match'] as Map<String, dynamic>;
    expect(job['match_id'], match['id']);
    expect(match['session_id'], sessionId);
    expect(match['group_id'], groupId);
    expect(match['score_red'], 2);
    expect(match['score_white'], 1);
    final playedAt = DateTime.parse(match['played_at'] as String);
    expect(
      playedAt.difference(DateTime.parse(startTs)).inSeconds.abs(),
      lessThan(5),
    );
    expect(match['duration_seconds'] as int, greaterThanOrEqualTo(300));

    final lineups = job['lineups'] as List<Map<String, dynamic>>;
    expect(lineups.length, 6);
    expect(
      lineups.where((l) => l['is_goalkeeper'] == true).map((l) => l['player_id']).toSet(),
      {'gkR', 'gkW'},
    );

    final jobEvents = job['events'] as List<Map<String, dynamic>>;
    expect(jobEvents.length, 2);
    expect(jobEvents[0]['player_id'], 'p1');
    expect(jobEvents[0]['assist_player_id'], 'p2');
    expect(jobEvents[0]['event_type'], 'goal');
    expect(jobEvents[0]['team'], 'red');
    expect(jobEvents[0]['event_time'], '01:30');
    expect(jobEvents[0].containsKey('match_id'), isFalse);

    expect(jobEvents[1]['player_id'], 'p3');
    expect(jobEvents[1]['assist_player_id'], isNull);
    expect(jobEvents[1]['event_type'], 'own_goal');
    expect(jobEvents[1]['team'], 'white');
    expect(jobEvents[1]['event_time'], '03:00');
    expect(jobEvents[1].containsKey('match_id'), isFalse);

    // 3) matchRecord salvo no histórico local.
    expect(history.sessionIds, [sessionId]);
    final record = history.records.single;
    expect(record['match_duration'], startsWith('05:0'));
    expect(record['scoreRed'], 2);
    expect(record['scoreWhite'], 1);
    expect((record['events'] as List).length, 2);
    final players = record['players'] as Map<String, dynamic>;
    expect((players['red'] as List).length, 2);
    expect((players['white'] as List).length, 2);
    expect((players['gk_red'] as Map)['id'], 'gkR');
    expect((players['gk_white'] as Map)['id'], 'gkW');

    // 4) Diálogo de confirmação aberto.
    expect(find.byType(MatchFinishConfirmationDialog), findsOneWidget);

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });
}
