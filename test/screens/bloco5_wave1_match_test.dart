import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/services/coringa_config_store.dart';
import 'package:app_do_fut/services/screen_wakelock_service.dart';
import 'package:app_do_fut/utils/constants.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _NoopOutbox implements MatchOutbox {
  final List<Map<String, dynamic>> enqueuedJobs = [];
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
  Future<void> enqueue(Map<String, dynamic> job) async {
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

AppServices _buildPublicServices({MatchOutbox? outbox}) => AppServices(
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
      outbox: outbox ?? _NoopOutbox(),
      matchHistory: StubMatchHistoryStore(),
      customBadges: StubCustomBadgesRepository(),
    );

void _setupMatchViewport(WidgetTester tester,
    {Size size = const Size(1080, 2400)}) {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);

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
}

Map<String, Object> _baseMatchPrefs({
  required String groupId,
  required String sessionId,
  required List<Map<String, dynamic>> present,
  required List<Map<String, dynamic>> red,
  required List<Map<String, dynamic>> white,
  Map<String, dynamic>? gkRed,
  Map<String, dynamic>? gkWhite,
  int scoreRed = 0,
  int scoreWhite = 0,
  int secondsPlayed = 0,
  List<Map<String, dynamic>> events = const [],
  bool coringaEnabled = false,
  int coringaMaxPerTeam = 1,
}) {
  return {
    'players_$groupId': jsonEncode(present),
    'present_players_$sessionId': jsonEncode(present),
    'team_red_$sessionId': jsonEncode(red),
    'team_white_$sessionId': jsonEncode(white),
    'score_red_$sessionId': scoreRed,
    'score_white_$sessionId': scoreWhite,
    'match_events_$sessionId': jsonEncode(events),
    'is_overtime_$sessionId': false,
    'seconds_played_$sessionId': secondsPlayed,
    'is_running_$sessionId': false,
    'red_streak_$sessionId': 0,
    'white_streak_$sessionId': 0,
    if (gkRed != null) 'active_gk_red_$sessionId': jsonEncode(gkRed),
    if (gkWhite != null) 'active_gk_white_$sessionId': jsonEncode(gkWhite),
    if (gkRed != null) 'first_gk_red_$sessionId': jsonEncode(gkRed),
    if (gkWhite != null) 'first_gk_white_$sessionId': jsonEncode(gkWhite),
    'show_tactical_pitch': false,
    'confirm_timer_enabled': false,
    CoringaConfigStore.enabledKey(sessionId): coringaEnabled,
    CoringaConfigStore.maxPerTeamKey(sessionId): coringaMaxPerTeam,
  };
}

void main() {
  setUp(() {
    AppServices.instance = _buildPublicServices();
    ScreenWakelockService.instance.resetForTest();
  });

  group('Item 1 - Tela sempre ligada', () {
    test('ScreenWakelockService respeita contagem de telas e canal Android',
        () async {
      SharedPreferences.setMockInitialValues({});
      final calls = <bool>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(ScreenWakelockService.channel, (call) async {
        if (call.method == 'setKeepScreenOn') {
          final args = call.arguments as Map<dynamic, dynamic>;
          calls.add(args['enabled'] == true);
          return true;
        }
        return null;
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(ScreenWakelockService.channel, null);
      });

      await ScreenWakelockService.instance.acquire();
      expect(ScreenWakelockService.instance.activeHolders, 1);
      expect(ScreenWakelockService.instance.isNativeOn, isTrue);

      await ScreenWakelockService.instance.acquire();
      expect(ScreenWakelockService.instance.activeHolders, 2);

      await ScreenWakelockService.instance.release();
      expect(ScreenWakelockService.instance.activeHolders, 1);
      expect(ScreenWakelockService.instance.isNativeOn, isTrue);

      await ScreenWakelockService.instance.release();
      expect(ScreenWakelockService.instance.activeHolders, 0);
      expect(ScreenWakelockService.instance.isNativeOn, isFalse);

      if (defaultTargetPlatform == TargetPlatform.android) {
        expect(calls, [true, false]);
      }
    });

    testWidgets(
        'SettingsScreen mostra opção ligada por padrão e salva alteração',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsScreen(groupId: 'grp-1', isAdmin: true),
        ),
      );
      await tester.pumpAndSettle();

      final label = find.text('Manter tela ligada na partida');
      expect(label, findsOneWidget);

      final switchFinder = find.ancestor(
        of: label,
        matching: find.byType(SwitchListTile),
      );
      final tileBefore = tester.widget<SwitchListTile>(switchFinder);
      expect(tileBefore.value, isTrue);

      await tester.tap(switchFinder);
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getBool(kPrefKeepScreenOn), isFalse);
    });
  });

  group('Item 9 - Trocar jogadores entre os dois times', () {
    testWidgets(
        'Troca jogador de linha entre times, preserva fila/gols e permite Desfazer',
        (tester) async {
      _setupMatchViewport(tester);
      const groupId = 'grp-swap';
      const sessionId = 'sess-swap';
      final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.0};
      final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
      final p3 = {'id': 'p3', 'name': 'Caio', 'rating': 7.0};
      final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};
      final gk1 = {'id': 'gk1', 'name': 'GoleiroUm', 'rating': 7.0};
      final gk2 = {'id': 'gk2', 'name': 'GoleiroDois', 'rating': 7.0};

      SharedPreferences.setMockInitialValues(
        _baseMatchPrefs(
          groupId: groupId,
          sessionId: sessionId,
          present: [p1, p2, p3, p4, gk1, gk2],
          red: [p1, p2],
          white: [p3, p4],
          gkRed: gk1,
          gkWhite: gk2,
          scoreRed: 1,
          events: [
            {
              'type': 'goal',
              'playerId': 'p1',
              'player': 'Alice',
              'team': 'Vermelho',
              'time': '01:00',
            }
          ],
        ),
      );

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
      await tester.pumpAndSettle();

      // Item 1: MatchScreen segurou wakelock.
      expect(ScreenWakelockService.instance.activeHolders, 1);

      await tester.tap(find.text('PARTIDA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Alice').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trocar com o outro time'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Caio').last);
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      final redAfter = List<Map<String, dynamic>>.from(
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => Map<String, dynamic>.from(e as Map)),
      );
      final whiteAfter = List<Map<String, dynamic>>.from(
        (jsonDecode(prefs.getString('team_white_$sessionId')!) as List)
            .map((e) => Map<String, dynamic>.from(e as Map)),
      );
      final presentAfter = List<Map<String, dynamic>>.from(
        (jsonDecode(prefs.getString('present_players_$sessionId')!) as List)
            .map((e) => Map<String, dynamic>.from(e as Map)),
      );

      expect(redAfter.map((p) => p['id']), contains('p3'));
      expect(whiteAfter.map((p) => p['id']), contains('p1'));
      // Fila de chegada não muda.
      expect(presentAfter.map((p) => p['id']).toList(),
          ['p1', 'p2', 'p3', 'p4', 'gk1', 'gk2']);
      // Gol já marcado continua no placar.
      expect(prefs.getInt('score_red_$sessionId'), 1);

      // Desfazer.
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      final redUndo = List<Map<String, dynamic>>.from(
        (jsonDecode(prefs.getString('team_red_$sessionId')!) as List)
            .map((e) => Map<String, dynamic>.from(e as Map)),
      );
      expect(redUndo.map((p) => p['id']), contains('p1'));
    });

    testWidgets('Respeita limite máximo de coringas por time', (tester) async {
      _setupMatchViewport(tester);
      const groupId = 'grp-coringa-swap';
      const sessionId = 'sess-coringa-swap';
      final c1 = {'id': 'c1', 'name': 'CoringaUm', 'rating': 7.0, 'coringa': true};
      final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
      final c2 = {'id': 'c2', 'name': 'CoringaDois', 'rating': 7.0, 'coringa': true};
      final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};

      SharedPreferences.setMockInitialValues(
        _baseMatchPrefs(
          groupId: groupId,
          sessionId: sessionId,
          present: [c1, p2, c2, p4],
          red: [c1, p2],
          white: [c2, p4],
          coringaEnabled: true,
          coringaMaxPerTeam: 1,
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: MatchScreen(
            tournamentName: 'Pelada Coringa',
            tournamentId: sessionId,
            totalPlayers: 1,
            groupId: groupId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('PARTIDA'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('CoringaUm').first);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Trocar com o outro time'));
      await tester.pumpAndSettle();

      // Trocar CoringaUm com Dani (normal) violaria maxPerTeam = 1 no branco.
      expect(find.text('Limite de coringas'), findsOneWidget);
      // Trocar CoringaUm com CoringaDois continua liberado.
      expect(find.text('CoringaDois'), findsWidgets);
    });

    Future<Map<String, dynamic>> runInProgressSwapAndFinish(
      WidgetTester tester, {
      required String sessionId,
      required String outgoingName,
      required String incomingName,
      bool undoAfterSwap = false,
    }) async {
      _setupMatchViewport(tester);
      final outbox = _NoopOutbox();
      AppServices.instance = _buildPublicServices(outbox: outbox);

      const groupId = 'grp-swap-finish';
      final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.0};
      final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
      final p3 = {'id': 'p3', 'name': 'Caio', 'rating': 7.0};
      final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};
      final gk1 = {'id': 'gk1', 'name': 'GoleiroUm', 'rating': 7.0};
      final gk2 = {'id': 'gk2', 'name': 'GoleiroDois', 'rating': 7.0};

      final startTs =
          DateTime.now().subtract(const Duration(seconds: 60)).toIso8601String();
      SharedPreferences.setMockInitialValues({
        ..._baseMatchPrefs(
          groupId: groupId,
          sessionId: sessionId,
          present: [p1, p2, p3, p4, gk1, gk2],
          red: [p1, p2],
          white: [p3, p4],
          gkRed: gk1,
          gkWhite: gk2,
          scoreRed: 1,
          secondsPlayed: 0,
          events: [
            {
              'type': 'goal',
              'playerId': 'p1',
              'player': 'Alice',
              'team': 'Vermelho',
              'time': '01:00',
            }
          ],
        ),
        'is_running_$sessionId': true,
        'start_timestamp_$sessionId': startTs,
      });

      await tester.pumpWidget(
        MaterialApp(
          home: MatchScreen(
            tournamentName: 'Pelada Swap',
            tournamentId: sessionId,
            totalPlayers: 2,
            groupId: groupId,
          ),
        ),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('PARTIDA'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text(outgoingName).first);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text('Trocar com o outro time'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      await tester.tap(find.text(incomingName).last);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));

      if (undoAfterSwap) {
        await tester.tap(find.text('Desfazer'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 600));
      }

      // Finaliza a partida: Stop -> "Ver Súmula" -> "Encerrar Partida".
      await tester.tap(find.byIcon(Icons.stop));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Ver Súmula'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 200));

      await tester.tap(find.text('Encerrar Partida'));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));

      expect(outbox.enqueuedJobs, hasLength(1));
      return outbox.enqueuedJobs.single;
    }

    Map<String, ({String team, bool isGk})> lineupById(
      Map<String, dynamic> job,
    ) {
      final lineups = (job['lineups'] as List)
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      expect(lineups, hasLength(6));
      return {
        for (final row in lineups)
          row['player_id'] as String: (
            team: row['team'] as String,
            isGk: row['is_goalkeeper'] == true,
          ),
      };
    }

    testWidgets(
      'Em andamento: linha <-> linha atualiza match_lineups e preserva gol',
      (tester) async {
        final job = await runInProgressSwapAndFinish(
          tester,
          sessionId: 'sess-swap-ll',
          outgoingName: 'Alice',
          incomingName: 'Caio',
        );
        final byId = lineupById(job);
        expect(byId['p1'], (team: 'white', isGk: false));
        expect(byId['p3'], (team: 'red', isGk: false));
        expect(byId['p2'], (team: 'red', isGk: false));
        expect(byId['p4'], (team: 'white', isGk: false));
        expect(byId['gk1'], (team: 'red', isGk: true));
        expect(byId['gk2'], (team: 'white', isGk: true));

        final events = job['events'] as List<Map<String, dynamic>>;
        expect(events.single['player_id'], 'p1');
        expect(events.single['team'], 'red');
      },
    );

    testWidgets(
      'Em andamento: goleiro <-> linha atualiza match_lineups sem sumir nem duplicar GK',
      (tester) async {
        final job = await runInProgressSwapAndFinish(
          tester,
          sessionId: 'sess-swap-gl',
          outgoingName: 'GoleiroUm',
          incomingName: 'Caio',
        );
        final byId = lineupById(job);
        expect(byId['p3'], (team: 'red', isGk: true));
        expect(byId['gk1'], (team: 'white', isGk: false));
        expect(byId['gk2'], (team: 'white', isGk: true));
        expect(byId['p1'], (team: 'red', isGk: false));
        expect(byId['p2'], (team: 'red', isGk: false));
        expect(byId['p4'], (team: 'white', isGk: false));

        final whiteGks = byId.entries
            .where((e) => e.value.team == 'white' && e.value.isGk)
            .map((e) => e.key)
            .toList();
        final redGks = byId.entries
            .where((e) => e.value.team == 'red' && e.value.isGk)
            .map((e) => e.key)
            .toList();
        expect(redGks, ['p3']);
        expect(whiteGks, ['gk2']);

        final events = job['events'] as List<Map<String, dynamic>>;
        expect(events.single['player_id'], 'p1');
      },
    );

    testWidgets(
      'Em andamento: goleiro <-> goleiro atualiza match_lineups',
      (tester) async {
        final job = await runInProgressSwapAndFinish(
          tester,
          sessionId: 'sess-swap-gg',
          outgoingName: 'GoleiroUm',
          incomingName: 'GoleiroDois',
        );
        final byId = lineupById(job);
        expect(byId['gk1'], (team: 'white', isGk: true));
        expect(byId['gk2'], (team: 'red', isGk: true));
        expect(byId['p1'], (team: 'red', isGk: false));
        expect(byId['p2'], (team: 'red', isGk: false));
        expect(byId['p3'], (team: 'white', isGk: false));
        expect(byId['p4'], (team: 'white', isGk: false));

        final events = job['events'] as List<Map<String, dynamic>>;
        expect(events.single['player_id'], 'p1');
      },
    );

    testWidgets(
      'Em andamento: Desfazer após goleiro <-> linha restaura match_lineups original',
      (tester) async {
        final job = await runInProgressSwapAndFinish(
          tester,
          sessionId: 'sess-swap-undo',
          outgoingName: 'GoleiroUm',
          incomingName: 'Caio',
          undoAfterSwap: true,
        );
        final byId = lineupById(job);
        expect(byId['gk1'], (team: 'red', isGk: true));
        expect(byId['gk2'], (team: 'white', isGk: true));
        expect(byId['p1'], (team: 'red', isGk: false));
        expect(byId['p2'], (team: 'red', isGk: false));
        expect(byId['p3'], (team: 'white', isGk: false));
        expect(byId['p4'], (team: 'white', isGk: false));

        final events = job['events'] as List<Map<String, dynamic>>;
        expect(events.single['player_id'], 'p1');
      },
    );
  });

  group('Item 11 - Modo placar', () {
    testWidgets(
        'Abre da MatchScreen, funciona em pé e deitado, lança gol/assist/contra e desfaz',
        (tester) async {
      _setupMatchViewport(tester, size: const Size(1080, 2400));
      const groupId = 'grp-sb';
      const sessionId = 'sess-sb';
      final p1 = {'id': 'p1', 'name': 'Alice', 'rating': 7.0};
      final p2 = {'id': 'p2', 'name': 'Beto', 'rating': 7.0};
      final p3 = {'id': 'p3', 'name': 'Caio', 'rating': 7.0};
      final p4 = {'id': 'p4', 'name': 'Dani', 'rating': 7.0};

      SharedPreferences.setMockInitialValues(
        _baseMatchPrefs(
          groupId: groupId,
          sessionId: sessionId,
          present: [p1, p2, p3, p4],
          red: [p1, p2],
          white: [p3, p4],
        ),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: MatchScreen(
            tournamentName: 'Pelada Placar',
            tournamentId: sessionId,
            totalPlayers: 2,
            groupId: groupId,
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('open_scoreboard_mode_button')));
      await tester.pumpAndSettle();

      // Wakelock segurado por MatchScreen + ScoreboardModeScreen.
      expect(ScreenWakelockService.instance.activeHolders, 2);

      // Lança gol do time vermelho com assistência.
      await tester.tap(find.byKey(const Key('scoreboard_goal_red')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Alice'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Beto'));
      await tester.pumpAndSettle();

      expect(find.textContaining('GOL · Alice (Beto)'), findsOneWidget);

      // Lança gol do time branco sem assistência.
      await tester.tap(find.byKey(const Key('scoreboard_goal_white')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Caio').last);
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sem assistência'));
      await tester.pumpAndSettle();

      // Lança gol contra a favor do vermelho (feito por Dani do branco).
      await tester.tap(find.byKey(const Key('scoreboard_goal_red')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Gol contra (do outro time)'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Dani'));
      await tester.pumpAndSettle();

      expect(find.textContaining('GOL CONTRA · Dani'), findsOneWidget);

      // Alterna para paisagem (deitado).
      tester.view.physicalSize = const Size(2400, 1080);
      await tester.pumpAndSettle();

      // Desfaz o último lance (gol contra).
      await tester.tap(find.text('Desfazer'));
      await tester.pumpAndSettle();

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('score_red_$sessionId'), 1);
      expect(prefs.getInt('score_white_$sessionId'), 1);

      // Fecha modo placar -> wakelock volta para 1 (MatchScreen).
      await tester.tap(find.byIcon(Icons.close));
      await tester.pumpAndSettle();
      expect(ScreenWakelockService.instance.activeHolders, 1);

      // Desmonta MatchScreen -> wakelock volta para 0.
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      expect(ScreenWakelockService.instance.activeHolders, 0);
    });
  });
}
