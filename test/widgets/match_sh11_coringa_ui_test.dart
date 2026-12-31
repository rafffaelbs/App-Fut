import 'package:app_do_fut/screens/match/in_game_options_sheet.dart';
import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:app_do_fut/widgets/match/next_teams_tab.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('NextTeamsTab separa fila de coringas e exibe selo CORINGA/DESCANSANDO',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: NextTeamsTab(
            waitingPlayers: const [
              {'id': 'n1', 'name': 'Normal Um', 'overall': 70},
            ],
            coringaWaiting: const [
              {'id': 'c1', 'name': 'Coringa Ativo', 'overall': 65, 'coringa': true},
              {
                'id': 'c2',
                'name': 'Coringa Descanso',
                'overall': 60,
                'coringa': true,
                'coringa_descansando': true,
              },
            ],
            coringaEnabled: true,
            coringaMaxPerTeam: 2,
            teamSize: 5,
            finishedMatches: const [],
            sessionStartTime: null,
            pidOf: (p) => p['id'].toString(),
            goalkeeperNoteOf: (_) => null,
            onReorder: (_, __) {},
            onTapPlayer: (_) {},
          ),
        ),
      ),
    );

    expect(find.text('Fila de Coringas (máx. 2/time)'), findsOneWidget);
    expect(find.text('CORINGA'), findsOneWidget);
    expect(find.text('DESCANSANDO'), findsOneWidget);
    expect(find.text('Coringa Ativo'), findsOneWidget);
    expect(find.text('Coringa Descanso'), findsOneWidget);
    expect(find.text('Normal Um'), findsOneWidget);
  });

  testWidgets('MatchFinishConfirmationDialog exibe opção de descanso de coringas e repassa flag',
      (tester) async {
    bool? receivedRest;
    final action = MatchExitAction(
      type: MatchExitType.removeWhite,
      title: 'Tirar o Time Branco',
      badgeText: 'Ação Manual',
      description: 'desc',
      leavingSummary: 'Time Branco',
      stayingSummary: 'Time Vermelho',
      leavers: const [{'name': 'B1'}],
      entering: const [{'name': 'E1'}],
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MatchFinishConfirmationDialog(
            scoreRed: 1,
            scoreWhite: 0,
            resultTitle: 'Vitória',
            resultColor: Colors.red,
            defaultAction: action,
            manualOptions: [action],
            timerEnabled: false,
            showCoringasRestOption: true,
            onConfirm: (_) {},
            onConfirmFull: (_, __, rest) => receivedRest = rest,
          ),
        ),
      ),
    );

    expect(find.text('Coringas descansam na próxima'), findsOneWidget);
    await tester.tap(find.text('Coringas descansam na próxima'));
    await tester.pump();
    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    expect(receivedRest, isTrue);
  });

  testWidgets('showInGameOptionsSheet bloqueia desativar coringa em campo e permite tirar/trocar',
      (tester) async {
    bool removed = false;
    bool swapped = false;
    bool blocked = false;

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => showInGameOptionsSheet(
                context: context,
                player: const {'id': 'c1', 'name': 'Coringa 1', 'coringa': true},
                isGk: false,
                isLinePlayer: true,
                onGoal: () {},
                onOwnGoal: () {},
                onYellowCard: () {},
                onRedCard: () {},
                onSwapGoalkeeper: () {},
                onSubstitute: () {},
                coringaEnabled: true,
                isCoringaPlayer: true,
                onRemoveCoringaWithoutSub: () => removed = true,
                onSwapWithNextCoringa: () => swapped = true,
                onDeactivateCoringaBlocked: () => blocked = true,
              ),
              child: const Text('Abrir'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Tirar coringa'), findsOneWidget);
    expect(find.text('Trocar coringa'), findsOneWidget);
    expect(find.text('Desativar coringa (bloqueado)'), findsOneWidget);

    await tester.tap(find.text('Desativar coringa (bloqueado)'));
    await tester.pumpAndSettle();
    expect(blocked, isTrue);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tirar coringa'));
    await tester.pumpAndSettle();
    expect(removed, isTrue);

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Trocar coringa'));
    await tester.pumpAndSettle();
    expect(swapped, isTrue);
  });
}
