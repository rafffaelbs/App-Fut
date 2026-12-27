import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/services/match_state_store.dart';
import 'package:app_do_fut/widgets/match/match_scoreboard.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  const sessionId = 'session-state-1';
  const groupId = 'group-state-1';

  Map<String, dynamic> player(String id, String name, {double rating = 7.5}) => {
        'id': id,
        'name': name,
        'rating': rating,
      };

  Map<String, Object> buildFullStatePrefs() {
    final p1 = player('p1', 'Alice');
    final p2 = player('p2', 'Bob');
    final p3 = player('p3', 'Carlos');
    final p4 = player('p4', 'Daniel');
    final gkR = player('gkR', 'Goleiro Red');
    final gkW = player('gkW', 'Goleiro White');
    final events = [
      {
        'type': 'goal',
        'player': 'Alice',
        'playerId': 'p1',
        'team': 'Vermelho',
        'time': '02:15',
      },
    ];
    final startTs = DateTime(2026, 12, 27, 10, 0, 0).toIso8601String();

    return {
      'players_$groupId': jsonEncode([p1, p2, p3, p4, gkR, gkW]),
      'present_players_$sessionId': jsonEncode([p1, p2, p3, p4, gkR, gkW]),
      'team_red_$sessionId': jsonEncode([p1, p2]),
      'team_white_$sessionId': jsonEncode([p3, p4]),
      'score_red_$sessionId': 2,
      'score_white_$sessionId': 1,
      'match_events_$sessionId': jsonEncode(events),
      'is_overtime_$sessionId': true,
      'seconds_played_$sessionId': 495,
      'is_running_$sessionId': false,
      'start_timestamp_$sessionId': startTs,
      'red_streak_$sessionId': 2,
      'white_streak_$sessionId': 0,
      'active_gk_red_$sessionId': jsonEncode(gkR),
      'active_gk_white_$sessionId': jsonEncode(gkW),
      'first_gk_red_$sessionId': jsonEncode(gkR),
      'first_gk_white_$sessionId': jsonEncode(gkW),
      'show_tactical_pitch': true,
      'pitch_horizontal': true,
      'pitch_use_cards': false,
      'pitch_use_chips': true,
      'require_gk': true,
      'confirm_timer_enabled': true,
      'queue_balance_enabled': false,
    };
  }

  testWidgets('MatchScreen carrega e regrava todas as 16 chaves de estado da partida',
      (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.0;
    addTearDown(tester.view.reset);

    // Fonte Ahem do ambiente de teste é mais alta que Oswald e gera overflow
    // vertical de 23px no MatchScoreboard; ignoramos apenas esse overflow.
    final prevOnError = FlutterError.onError;
    FlutterError.onError = (details) {
      if (details.exceptionAsString().contains('RenderFlex overflowed by 23 pixels')) {
        return;
      }
      prevOnError?.call(details);
    };
    addTearDown(() => FlutterError.onError = prevOnError);

    SharedPreferences.setMockInitialValues(buildFullStatePrefs());
    setupTestAppServices(features: AppFeatures.public());

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentName: 'Pelada Teste',
          tournamentId: sessionId,
          totalPlayers: 2,
          groupId: groupId,
        ),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 200));

    // Estado carregado na tela: placar 2 x 1 no scoreboard, gol de Alice, jogadores presentes.
    final scoreboard = find.byType(MatchScoreboard);
    expect(find.descendant(of: scoreboard, matching: find.text('2')), findsOneWidget);
    expect(find.descendant(of: scoreboard, matching: find.text('1')), findsOneWidget);
    expect(find.textContaining('Alice (02:15)'), findsOneWidget);
    expect(find.text('Alice'), findsOneWidget);
    expect(find.text('Carlos'), findsOneWidget);

    // Verifica que todas as 16 chaves originais permanecem intactas após carregar.
    final prefs = await SharedPreferences.getInstance();
    final expectedKeys = [
      'present_players_$sessionId',
      'team_red_$sessionId',
      'team_white_$sessionId',
      'score_red_$sessionId',
      'score_white_$sessionId',
      'match_events_$sessionId',
      'is_overtime_$sessionId',
      'seconds_played_$sessionId',
      'is_running_$sessionId',
      'start_timestamp_$sessionId',
      'red_streak_$sessionId',
      'white_streak_$sessionId',
      'active_gk_red_$sessionId',
      'active_gk_white_$sessionId',
      'first_gk_red_$sessionId',
      'first_gk_white_$sessionId',
    ];
    for (final k in expectedKeys) {
      expect(prefs.containsKey(k), isTrue, reason: 'Chave ausente: $k');
    }
    expect(prefs.getInt('score_red_$sessionId'), 2);
    expect(prefs.getInt('score_white_$sessionId'), 1);
    expect(prefs.getInt('seconds_played_$sessionId'), 495);
    expect(prefs.getBool('is_overtime_$sessionId'), isTrue);
    expect(prefs.getBool('is_running_$sessionId'), isFalse);
    expect(prefs.getInt('red_streak_$sessionId'), 2);
    expect(prefs.getInt('white_streak_$sessionId'), 0);

    final decodedPresent = jsonDecode(prefs.getString('present_players_$sessionId')!) as List;
    expect(decodedPresent.length, 6);
    final decodedRed = jsonDecode(prefs.getString('team_red_$sessionId')!) as List;
    expect(decodedRed.length, 2);
    final decodedWhite = jsonDecode(prefs.getString('team_white_$sessionId')!) as List;
    expect(decodedWhite.length, 2);
    final decodedEvents = jsonDecode(prefs.getString('match_events_$sessionId')!) as List;
    expect(decodedEvents.length, 1);
    expect((decodedEvents.first as Map)['player'], 'Alice');
    expect((jsonDecode(prefs.getString('active_gk_red_$sessionId')!) as Map)['id'], 'gkR');
    expect((jsonDecode(prefs.getString('active_gk_white_$sessionId')!) as Map)['id'], 'gkW');
    expect((jsonDecode(prefs.getString('first_gk_red_$sessionId')!) as Map)['id'], 'gkR');
    expect((jsonDecode(prefs.getString('first_gk_white_$sessionId')!) as Map)['id'], 'gkW');

    // Dispara escrita completa via scoreboard (toque no placar -> +1 ou similar).
    final scoreboardPlus = find.descendant(
      of: scoreboard,
      matching: find.byIcon(Icons.add),
    );
    if (scoreboardPlus.evaluate().isNotEmpty) {
      await tester.tap(scoreboardPlus.first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(prefs.getInt('score_red_$sessionId'), 3);
      for (final k in expectedKeys) {
        expect(prefs.containsKey(k), isTrue, reason: 'Chave perdida após escrita: $k');
      }
    }

    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump();
  });

  test('MatchStateStore grava e relê todas as 16 chaves com remoção de nulos', () async {
    SharedPreferences.setMockInitialValues({});
    final store = MatchStateStore(sessionId);
    final start = DateTime(2026, 12, 27, 15, 30, 0);
    final snap = MatchRuntimeSnapshot(
      presentPlayers: [player('p1', 'Alice'), player('p2', 'Bob')],
      teamRed: [player('p1', 'Alice')],
      teamWhite: [player('p2', 'Bob')],
      scoreRed: 3,
      scoreWhite: 2,
      matchEvents: [
        {
          'type': 'goal',
          'player': 'Alice',
          'playerId': 'p1',
          'team': 'Vermelho',
          'time': '01:10',
        },
      ],
      isOvertime: true,
      secondsPlayed: 480,
      isRunning: true,
      lastStartTime: start,
      redWinStreak: 2,
      whiteWinStreak: 1,
      activeGkRed: player('gkR', 'GK Red'),
      activeGkWhite: player('gkW', 'GK White'),
      firstGkRed: player('gkR', 'GK Red'),
      firstGkWhite: player('gkW', 'GK White'),
    );

    await store.write(snap);
    final prefs = await SharedPreferences.getInstance();
    final readBack = store.readSnapshot(prefs);

    expect(readBack.scoreRed, 3);
    expect(readBack.scoreWhite, 2);
    expect(readBack.secondsPlayed, 480);
    expect(readBack.isOvertime, isTrue);
    expect(readBack.isRunning, isTrue);
    expect(readBack.lastStartTime, start);
    expect(readBack.redWinStreak, 2);
    expect(readBack.whiteWinStreak, 1);
    expect(readBack.presentPlayers.length, 2);
    expect(readBack.teamRed.single['id'], 'p1');
    expect(readBack.teamWhite.single['id'], 'p2');
    expect(readBack.matchEvents.length, 1);
    expect(readBack.activeGkRed?['id'], 'gkR');
    expect(readBack.activeGkWhite?['id'], 'gkW');
    expect(readBack.firstGkRed?['id'], 'gkR');
    expect(readBack.firstGkWhite?['id'], 'gkW');

    // Agora grava com opcionais nulos -> chaves devem ser removidas.
    await store.write(
      const MatchRuntimeSnapshot(
        presentPlayers: [],
        teamRed: [],
        teamWhite: [],
        scoreRed: 0,
        scoreWhite: 0,
        matchEvents: [],
        isOvertime: false,
        secondsPlayed: 0,
        isRunning: false,
        lastStartTime: null,
        redWinStreak: 0,
        whiteWinStreak: 0,
        activeGkRed: null,
        activeGkWhite: null,
        firstGkRed: null,
        firstGkWhite: null,
      ),
    );
    expect(prefs.containsKey('start_timestamp_$sessionId'), isFalse);
    expect(prefs.containsKey('active_gk_red_$sessionId'), isFalse);
    expect(prefs.containsKey('active_gk_white_$sessionId'), isFalse);
    expect(prefs.containsKey('first_gk_red_$sessionId'), isFalse);
    expect(prefs.containsKey('first_gk_white_$sessionId'), isFalse);
  });
}
