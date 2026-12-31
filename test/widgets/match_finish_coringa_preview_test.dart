import 'package:app_do_fut/screens/match/coringa_exit_plan.dart';
import 'package:app_do_fut/utils/coringa_calculator.dart';
import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Map<String, dynamic> _p(
  String id,
  String name, {
  double overall = 70,
  bool coringa = false,
  bool resting = false,
  bool restingUsed = false,
  bool pending = false,
}) =>
    {
      'id': id,
      'name': name,
      'overall': overall,
      if (coringa) kCoringaField: true,
      if (resting) kCoringaRestingField: true,
      if (restingUsed) 'coringa_descanso_usado': true,
      if (pending) kCoringaPendingField: true,
    };

double _rating(Map<String, dynamic> p) => (p['overall'] as num).toDouble();

void main() {
  group('planCoringaEndOfMatch', () {
    test('distribui coringas por time (1 coringa vai para o time mais fraco)',
        () {
      final r1 = _p('r1', 'R1', overall: 80);
      final w1 = _p('w1', 'W1', overall: 60);
      final c1 = _p('c1', 'Coringa1', overall: 70, coringa: true);

      final plan = planCoringaEndOfMatch(
        coringaEnabled: true,
        pendingCoringaQueueDisable: false,
        coringaMaxPerTeam: 1,
        presentPlayers: [r1, w1, c1],
        nextTeamRed: [r1],
        nextTeamWhite: [w1],
        exitingCoringas: const [],
        restCoringas: false,
        ratingOf: _rating,
      );

      expect(plan.toRed, isEmpty);
      expect(plan.toWhite.map((p) => p['id']), ['c1']);
      expect(plan.enteringNoSide.map((p) => p['id']), ['c1']);
      expect(plan.coringaEnabledAfter, isTrue);
    });

    test('coringa que estava em campo continua quando não há outro na fila',
        () {
      final r1 = _p('r1', 'R1', overall: 65);
      final w1 = _p('w1', 'W1', overall: 80);
      final c1 = _p('c1', 'Coringa1', overall: 70, coringa: true);

      final plan = planCoringaEndOfMatch(
        coringaEnabled: true,
        pendingCoringaQueueDisable: false,
        coringaMaxPerTeam: 1,
        presentPlayers: [r1, w1, c1],
        nextTeamRed: [r1],
        nextTeamWhite: [w1],
        exitingCoringas: [c1],
        restCoringas: false,
        ratingOf: _rating,
      );

      expect(plan.toRed.map((p) => p['id']), ['c1']);
      expect(plan.toWhite, isEmpty);
    });

    test('respeita descanso individual, descanso já cumprido e caixa descansam',
        () {
      final r1 = _p('r1', 'R1', overall: 70);
      final w1 = _p('w1', 'W1', overall: 70);
      final cRest =
          _p('c1', 'DescansaAgora', coringa: true, resting: true);
      final cDoneRest = _p(
        'c2',
        'JaDescansou',
        coringa: true,
        resting: true,
        restingUsed: true,
      );

      final planNormal = planCoringaEndOfMatch(
        coringaEnabled: true,
        pendingCoringaQueueDisable: false,
        coringaMaxPerTeam: 1,
        presentPlayers: [r1, w1, cRest, cDoneRest],
        nextTeamRed: [r1],
        nextTeamWhite: [w1],
        exitingCoringas: const [],
        restCoringas: false,
        ratingOf: _rating,
      );

      // c1 está descansando nesta próxima, c2 já cumpriu o descanso e entra.
      expect(planNormal.entering.map((p) => p['id']), ['c2']);

      // Com caixa "Coringas descansam na próxima" marcada: ninguém entra.
      final planAllRest = planCoringaEndOfMatch(
        coringaEnabled: true,
        pendingCoringaQueueDisable: false,
        coringaMaxPerTeam: 1,
        presentPlayers: [r1, w1, cRest, cDoneRest],
        nextTeamRed: [r1],
        nextTeamWhite: [w1],
        exitingCoringas: const [],
        restCoringas: true,
        ratingOf: _rating,
      );
      expect(planAllRest.entering, isEmpty);
      expect(planAllRest.enteringNoSide, isEmpty);
    });

    test('efetiva coringa pendente e respeita desativação pendente da fila',
        () {
      final r1 = _p('r1', 'R1', overall: 70);
      final w1 = _p('w1', 'W1', overall: 70);
      final pendente = _p('p1', 'Pendente', overall: 65, pending: true);

      final planPending = planCoringaEndOfMatch(
        coringaEnabled: true,
        pendingCoringaQueueDisable: false,
        coringaMaxPerTeam: 1,
        presentPlayers: [r1, w1, pendente],
        nextTeamRed: [r1],
        nextTeamWhite: [w1],
        exitingCoringas: const [],
        restCoringas: false,
        ratingOf: _rating,
      );
      expect(planPending.entering.map((p) => p['id']), ['p1']);

      final planDisable = planCoringaEndOfMatch(
        coringaEnabled: true,
        pendingCoringaQueueDisable: true,
        coringaMaxPerTeam: 1,
        presentPlayers: [r1, w1, pendente],
        nextTeamRed: [r1],
        nextTeamWhite: [w1],
        exitingCoringas: const [],
        restCoringas: false,
        ratingOf: _rating,
      );
      expect(planDisable.coringaEnabledAfter, isFalse);
      expect(planDisable.entering, isEmpty);
    });
  });

  group('MatchFinishConfirmationDialog com coringas em Entra:', () {
    MatchExitAction buildAction({
      MatchExitType type = MatchExitType.removeWhite,
      bool sideUnknown = false,
    }) =>
        MatchExitAction(
          type: type,
          title: 'Tirar o Time Branco',
          badgeText: 'Sugestão',
          description: 'desc',
          leavingSummary: 'Time Branco',
          stayingSummary: 'Time Vermelho',
          leavers: const [
            {'id': 'w1', 'name': 'W1'},
          ],
          entering: const [
            {'id': 'q1', 'name': 'Q1'},
          ],
          coringasToRed: const [
            {'id': 'c1', 'name': 'C1'},
          ],
          coringasToWhite: const [
            {'id': 'c2', 'name': 'C2'},
          ],
          coringasNoSide: const [
            {'id': 'c1', 'name': 'C1'},
            {'id': 'c2', 'name': 'C2'},
          ],
          coringaSideUnknown: sideUnknown,
          leftTeamLabel: 'Vermelho',
          rightTeamLabel: 'Branco',
        );

    testWidgets(
        'exibe coringas por time, remove time ao marcar misturar e oculta ao marcar descansam',
        (tester) async {
      final action = buildAction();
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MatchFinishConfirmationDialog(
              scoreRed: 1,
              scoreWhite: 1,
              resultTitle: 'Empate!',
              resultColor: Colors.orange,
              defaultAction: action,
              manualOptions: [action],
              timerEnabled: false,
              showCoringasRestOption: true,
              onConfirm: (_) {},
              onConfirmMix: (_, _) {},
              onConfirmFull: (_, _, _) {},
            ),
          ),
        ),
      );

      // Por padrão: mostra normais + coringas por time.
      expect(
        find.text('Q1\nCoringas: Vermelho: C1 · Branco: C2'),
        findsOneWidget,
      );

      // Marca "Equilibrar os times em campo" (misturar): lista sem indicar time.
      await tester.tap(find.text('Equilibrar os times em campo'));
      await tester.pump();
      expect(find.text('Q1\nCoringas: C1, C2'), findsOneWidget);

      // Marca "Coringas descansam na próxima": coringas somem do "Entra:".
      await tester.tap(find.text('Coringas descansam na próxima'));
      await tester.pump();
      expect(find.text('Q1'), findsOneWidget);
      expect(find.textContaining('Coringas:'), findsNothing);
    });

    testWidgets('dividir após empate lista coringas sem indicar time',
        (tester) async {
      final action = buildAction(
        type: MatchExitType.splitWinner,
        sideUnknown: true,
      );
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MatchFinishConfirmationDialog(
              scoreRed: 0,
              scoreWhite: 0,
              resultTitle: 'Empate!',
              resultColor: Colors.orange,
              defaultAction: action,
              manualOptions: [action],
              timerEnabled: false,
              onConfirm: (_) {},
            ),
          ),
        ),
      );

      expect(find.text('Q1\nCoringas: C1, C2'), findsOneWidget);
      expect(find.textContaining('Vermelho:'), findsNothing);
    });
  });
}
