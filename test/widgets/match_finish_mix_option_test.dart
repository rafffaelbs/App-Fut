import 'package:app_do_fut/widgets/match/match_finish_confirmation_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  MatchExitAction action(MatchExitType t, {String? balance, String? queue}) =>
      MatchExitAction(
        type: t,
        title: 'Tirar o Time Branco',
        badgeText: 'Ação Manual',
        description: 'desc',
        leavingSummary: 'Time Branco',
        stayingSummary: 'Time Vermelho',
        leavers: const [{'name': 'B1'}],
        entering: const [{'name': 'E1'}],
        balanceNote: balance,
        queueNote: queue,
      );

  Future<void> pump(
    WidgetTester tester,
    MatchExitAction a, {
    void Function(MatchExitAction, bool)? onMix,
  }) {
    return tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: MatchFinishConfirmationDialog(
          scoreRed: 1,
          scoreWhite: 0,
          resultTitle: 'Vitória',
          resultColor: Colors.red,
          defaultAction: a,
          manualOptions: [a],
          timerEnabled: false,
          onConfirm: (_) {},
          onConfirmMix: onMix,
        ),
      ),
    ));
  }

  testWidgets('mostra equilíbrio e ajuste de fila quando informados', (tester) async {
    await pump(
      tester,
      action(MatchExitType.removeWhite,
          balance: 'diferença de força ≈ 0.8 pt', queue: 'João fica para o próximo jogo'),
    );
    expect(find.textContaining('diferença de força ≈ 0.8 pt'), findsOneWidget);
    expect(find.textContaining('João fica para o próximo jogo'), findsOneWidget);
  });

  testWidgets('sem notas: linhas extras não aparecem', (tester) async {
    await pump(tester, action(MatchExitType.removeWhite));
    expect(find.text('Equilíbrio:'), findsNothing);
    expect(find.text('Fila:'), findsNothing);
  });

  testWidgets('marcar "misturar todos" chama o callback com mixAll=true', (tester) async {
    bool? mix;
    await pump(tester, action(MatchExitType.removeWhite),
        onMix: (a, m) => mix = m);
    await tester.tap(find.byType(CheckboxListTile));
    await tester.pump();
    await tester.tap(find.text('Confirmar'));
    await tester.pump();
    expect(mix, isTrue);
  });

  testWidgets('dividir vencedor não mostra a opção de misturar', (tester) async {
    await pump(tester, action(MatchExitType.splitWinner), onMix: (_, __) {});
    expect(find.byType(CheckboxListTile), findsNothing);
  });

  testWidgets('Entra mostra todos os nomes sem cortar em 4 (SH9)', (tester) async {
    final a = MatchExitAction(
      type: MatchExitType.removeWhite,
      title: 'Tirar o Time Branco',
      badgeText: 'Ação Manual',
      description: 'desc',
      leavingSummary: 'W1, W2',
      stayingSummary: 'Time Vermelho',
      leavers: const [{'name': 'W1'}, {'name': 'W2'}],
      entering: const [
        {'name': 'Q1'},
        {'name': 'Q2'},
        {'name': 'W3'},
        {'name': 'W4'},
        {'name': 'W5'},
      ],
    );
    await pump(tester, a);
    expect(find.text('Q1, Q2, W3, W4, W5'), findsOneWidget);
    expect(find.textContaining('e +'), findsNothing);
  });
}
