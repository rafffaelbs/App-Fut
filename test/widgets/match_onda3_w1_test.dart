import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/models/team_style.dart';
import 'package:app_do_fut/screens/match/arrival_dialogs.dart';
import 'package:app_do_fut/screens/match/in_game_options_sheet.dart';
import 'package:app_do_fut/services/team_style_manager.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/utils/bench_time_calculator.dart';
import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:app_do_fut/widgets/match/match_scoreboard.dart';
import 'package:app_do_fut/widgets/match/next_teams_tab.dart';
import 'package:app_do_fut/widgets/match/order_arrival_tab.dart';
import 'package:app_do_fut/widgets/match/tactical_pitch.dart';
import 'package:app_do_fut/widgets/match/waiting_player_card.dart';
import 'package:app_do_fut/widgets/shared/app_sheet_drag_handle.dart';

import '../helpers/test_app_services.dart';

Widget _wrap(Widget child) {
  return MaterialApp(
    theme: AppTheme.build(
      const AppThemeSelection(
        style: AppStyle.sumula,
        color: AppThemeColor.azul,
        mode: ThemeMode.dark,
      ),
    ),
    home: Scaffold(body: child),
  );
}

Map<String, dynamic> _player(String id, String name) => {
      'id': id,
      'name': name,
      'overall': 80,
      'desistiu': false,
    };

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    setupTestAppServices();
    TeamStyleManager.instance.resetForTest();
  });

  group('Onda 3 @w1 — Partida', () {
    testWidgets('COM-02: OrderArrivalTab usa padding inferior de 84dp', (tester) async {
      await tester.pumpWidget(
        _wrap(
          OrderArrivalTab(
            presentPlayers: [_player('1', 'Gabriel'), _player('2', 'Lucas')],
            totalPlayersPerTeam: 5,
            pidOf: (p) => p['id'].toString(),
            onReorder: (_) {},
            onSwipeAbsent: (_) {},
            onSwipeArrived: (_) {},
            onTapPlayer: (_) {},
          ),
        ),
      );

      final list = tester.widget<ReorderableListView>(
        find.byType(ReorderableListView),
      );
      expect(list.padding, const EdgeInsets.fromLTRB(16, 16, 16, 84));
    });

    testWidgets('T1-13: MatchScoreboard usa shortLabel do uniforme ativo', (tester) async {
      await TeamStyleManager.instance.setLeft(
        const TeamStyle(TeamKit.vest, TeamColor.blue),
      );
      await TeamStyleManager.instance.setRight(
        const TeamStyle(TeamKit.bare, TeamColor.white),
      );

      await tester.pumpWidget(
        _wrap(
          MatchScoreboard(
            scoreRed: 2,
            scoreWhite: 1,
            redTeamRating: 7.5,
            whiteTeamRating: 7.2,
            timeString: '04:30',
            isMatchRunning: true,
            isOvertime: false,
            isReadyToStart: true,
            onUpdateScore: (_, _) {},
            onStart: () {},
            onPause: () {},
            onStop: () {},
          ),
        ),
      );

      expect(find.text('Colete Azul'), findsOneWidget);
      expect(find.text('Sem camisa'), findsOneWidget);
      expect(find.text('Time Colete Azul'), findsNothing);
      expect(find.text('Time sem camisa'), findsNothing);
    });

    testWidgets('T1-12 e T1-16: TacticalPitch move nomes dos times para acima do gramado e compacta formações', (tester) async {
      final red = [for (int i = 1; i <= 5; i++) _player('r$i', 'Red $i')];
      final white = [for (int i = 1; i <= 5; i++) _player('w$i', 'White $i')];

      await tester.pumpWidget(
        _wrap(
          SizedBox(
            width: 390,
            height: 600,
            child: TacticalPitch(
              teamSize: 5,
              teamRed: red,
              teamWhite: white,
              gkRed: _player('gkr', 'GK Red'),
              gkWhite: _player('gkw', 'GK White'),
              allStats: const {},
              motmPlayerId: null,
              onPlayerTap: (_, _) {},
              onGkRedTap: () {},
              onGkWhiteTap: () {},
              eventIconsOf: (_) => const [],
              availableHeight: 500,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // T1-16: sem ChoiceChips, com botão compacto "Formação: ..."
      expect(find.byType(ChoiceChip), findsNothing);
      expect(find.textContaining('Formação: '), findsOneWidget);

      // T1-12: nomes dos times ficam acima do CustomPaint do gramado
      final teamRedY = tester.getTopLeft(find.text('TIME VERMELHO')).dy;
      final teamWhiteY = tester.getTopLeft(find.text('TIME BRANCO')).dy;
      final pitchTopY = tester.getTopLeft(find.byType(ClipRRect).first).dy;
      expect(teamRedY, lessThan(pitchTopY));
      expect(teamWhiteY, lessThan(pitchTopY));
    });

    test('T1-17: WaitingPlayerCard.formatBenchText oculta tempo acima de 12h', () {
      final now = DateTime(2026, 12, 31, 20, 0);

      // Dentro do limite (<= 12h): mantém exibição normal com tempo
      final recent = WaitingBenchStats(
        hasPlayed: true,
        waitingSince: now.subtract(const Duration(minutes: 25)),
        completedMatchesSinceLastPlayed: 2,
      );
      expect(
        WaitingPlayerCard.formatBenchText(recent, now: now),
        'No banco há 25 min · 2 jogos',
      );

      // Acima de 12h (ex.: 257h16): oculta o tempo
      final stalePlayed0 = WaitingBenchStats(
        hasPlayed: true,
        waitingSince: now.subtract(const Duration(hours: 257, minutes: 16)),
        completedMatchesSinceLastPlayed: 0,
      );
      expect(
        WaitingPlayerCard.formatBenchText(stalePlayed0, now: now),
        'Aguardando',
      );

      final stalePlayed2 = WaitingBenchStats(
        hasPlayed: true,
        waitingSince: now.subtract(const Duration(hours: 257, minutes: 16)),
        completedMatchesSinceLastPlayed: 2,
      );
      expect(
        WaitingPlayerCard.formatBenchText(stalePlayed2, now: now),
        '2 jogos',
      );

      final staleDebut = WaitingBenchStats(
        hasPlayed: false,
        waitingSince: now.subtract(const Duration(hours: 48)),
        completedMatchesSinceLastPlayed: 1,
      );
      expect(
        WaitingPlayerCard.formatBenchText(staleDebut, now: now),
        'Ainda não jogou · 1 jogo',
      );
    });

    testWidgets('T1-18: NextTeamsTab exibe legenda para arrastar', (tester) async {
      await tester.pumpWidget(
        _wrap(
          NextTeamsTab(
            waitingPlayers: [_player('1', 'Gabriel'), _player('2', 'Lucas')],
            teamSize: 5,
            finishedMatches: const [],
            sessionStartTime: DateTime.now(),
            pidOf: (p) => p['id'].toString(),
            goalkeeperNoteOf: (_) => null,
            onReorder: (_, _) {},
            onTapPlayer: (_) {},
          ),
        ),
      );

      expect(
        find.text('Segure e arraste para mudar a ordem'),
        findsOneWidget,
      );
    });

    testWidgets('T3-07 e COM-06: showInGameOptionsSheet destaca Gol e tem AppSheetDragHandle', (tester) async {
      bool goalCalled = false;

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showInGameOptionsSheet(
                context: ctx,
                player: _player('1', 'Gabriel'),
                isGk: false,
                isLinePlayer: true,
                onGoal: () => goalCalled = true,
                onOwnGoal: () {},
                onYellowCard: () {},
                onRedCard: () {},
                onSwapGoalkeeper: () {},
                onSubstitute: () {},
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetDragHandle), findsOneWidget);
      final golBtn = find.widgetWithText(ElevatedButton, 'Gol');
      expect(golBtn, findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Gol contra'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Amarelo'), findsOneWidget);
      expect(find.widgetWithText(ActionChip, 'Vermelho'), findsOneWidget);

      await tester.tap(golBtn);
      await tester.pumpAndSettle();
      expect(goalCalled, isTrue);
    });

    testWidgets('COM-06: showSubstitutePlayerSheet exibe AppSheetDragHandle', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showSubstitutePlayerSheet(
                context: ctx,
                outgoing: _player('1', 'Gabriel'),
                candidates: [_player('2', 'Lucas')],
                onSelectIncoming: (_) {},
                onRemoveOnly: () {},
              ),
              child: const Text('Substituir'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Substituir'));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetDragHandle), findsOneWidget);
      expect(find.text('Substituir Gabriel'), findsOneWidget);
    });

    testWidgets('COM-06, T3-10 e T3-11: showMatchSettingsSheet tem drag handle, 2 blocos e switches herdam tema', (tester) async {
      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showMatchSettingsSheet(
                context: ctx,
                showTacticalPitch: true,
                pitchHorizontal: true,
                pitchUseChips: false,
                requireGk: true,
                confirmTimerEnabled: true,
                queueBalanceEnabled: true,
                onSetShowTacticalPitch: (_) async {},
                onSetPitchHorizontal: (_) {},
                onSetPitchUseChips: (_) {},
                onSetRequireGk: (_) {},
                onSetConfirmTimerEnabled: (_) {},
                onSetQueueBalanceEnabled: (_) {},
                coringaEnabled: true,
                coringaMaxPerTeam: 1,
                onSetCoringaConfig: (_, _) async {},
              ),
              child: const Text('Config'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Config'));
      await tester.pumpAndSettle();

      expect(find.byType(AppSheetDragHandle), findsOneWidget);
      expect(find.text('Visual do campo'), findsOneWidget);
      expect(find.text('Regras desta pelada'), findsOneWidget);

      // T3-10: nenhum SwitchListTile sobrescreve activeThumbColor manualmente
      final switches = tester.widgetList<SwitchListTile>(
        find.byType(SwitchListTile),
      );
      expect(switches.length, greaterThanOrEqualTo(6));
      for (final sw in switches) {
        expect(sw.activeThumbColor, isNull);
      }
    });

    testWidgets('T3-13 e COM-06: MatchFinishConfirmationDialog tem botão Cancelar e drag handle no sheet manual', (tester) async {
      bool confirmed = false;
      final action = MatchExitAction(
        type: MatchExitType.removeWhite,
        title: 'Tirar o Time Branco',
        badgeText: 'Padrão',
        description: 'Sai quem perdeu.',
        leavingSummary: 'Branco',
        stayingSummary: 'Vermelho',
        leavers: [_player('1', 'A')],
        entering: [_player('2', 'B')],
      );

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (ctx) => ElevatedButton(
              onPressed: () => showDialog(
                context: ctx,
                builder: (_) => MatchFinishConfirmationDialog(
                  scoreRed: 2,
                  scoreWhite: 0,
                  resultTitle: 'Vitória do VERMELHO!',
                  resultColor: Colors.redAccent,
                  defaultAction: action,
                  manualOptions: [action],
                  timerEnabled: false,
                  onConfirm: (_) => confirmed = true,
                ),
              ),
              child: const Text('Encerrar'),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Encerrar'));
      await tester.pumpAndSettle();

      // Abre sheet manual e verifica AppSheetDragHandle (COM-06)
      await tester.tap(find.text('Alterar na Mão'));
      await tester.pumpAndSettle();
      expect(find.byType(AppSheetDragHandle), findsOneWidget);
      await tester.tap(find.text('Tirar o Time Branco').last);
      await tester.pumpAndSettle();

      // T3-13: Cancelar fecha o diálogo sem confirmar
      expect(find.widgetWithText(TextButton, 'Cancelar'), findsOneWidget);
      await tester.tap(find.widgetWithText(TextButton, 'Cancelar'));
      await tester.pumpAndSettle();

      expect(confirmed, isFalse);
      expect(find.byType(MatchFinishConfirmationDialog), findsNothing);
    });
  });
}
