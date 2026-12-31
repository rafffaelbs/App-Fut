import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:app_do_fut/widgets/player/player_overall_section.dart';

Widget _host(Widget child) => MaterialApp(
      home: Scaffold(body: SingleChildScrollView(child: child)),
    );

void main() {
  testWidgets('renderiza nota, overall e detalhes neutros da comunidade',
      (tester) async {
    var breakdownTapped = false;

    await tester.pumpWidget(_host(PlayerOverallSection(
      nota: 7.5,
      overall: 72,
      playerStats: const {
        'games': 10,
        'wins': 6,
        'draws': 2,
        'losses': 2,
        'goals': 8,
        'assists': 4,
        'yellow': 1,
        'red': 0,
      },
      advancedStats: const {
        'ownGoals': 0,
        'cleanSheets': 2,
        'hatTricks': 1,
        'comebackGoals': 1,
        'clutchGoals': 2,
      },
      community: const CommunityAttributes(),
      ratingColorBuilder: (_) => Colors.green,
      onShowRatingBreakdown: () => breakdownTapped = true,
    )));

    expect(find.text('Nota do App'), findsOneWidget);
    expect(find.text('Histórico completo'), findsOneWidget);
    expect(find.text('7.5 / 10'), findsOneWidget);
    expect(find.text('72'), findsOneWidget);
    expect(
      find.text(
        'Ainda sem avaliação da comunidade: usando ${kCommunityNeutral.round()} (neutro)',
      ),
      findsOneWidget,
    );

    await tester.tap(find.text('Ver quanto vale cada número'));
    await tester.pumpAndSettle();
    expect(breakdownTapped, isTrue);
  });

  testWidgets('mostra detalhe correto para override e média dos 6 atributos',
      (tester) async {
    await tester.pumpWidget(_host(PlayerOverallSection(
      nota: 8.0,
      overall: 85,
      playerStats: const {},
      advancedStats: const {},
      community: const CommunityAttributes(ratingOverride: 90),
      ratingColorBuilder: (_) => Colors.green,
      onShowRatingBreakdown: () {},
    )));

    expect(
      find.text('Valor informado diretamente pelo admin'),
      findsOneWidget,
    );

    await tester.pumpWidget(_host(PlayerOverallSection(
      nota: 8.0,
      overall: 82,
      playerStats: const {},
      advancedStats: const {},
      community: const CommunityAttributes(
        pac: 80,
        sho: 80,
        pas: 80,
        dri: 80,
        def: 80,
        phy: 80,
      ),
      ratingColorBuilder: (_) => Colors.green,
      onShowRatingBreakdown: () {},
    )));

    expect(
      find.text('Média simples dos 6 atributos (RIT, FIN, PAS, DRI, DEF, FIS)'),
      findsOneWidget,
    );
  });

  testWidgets('showPlayerRatingBreakdownDialog exibe a nota atual e fecha',
      (tester) async {
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(
          builder: (context) => ElevatedButton(
            onPressed: () => showPlayerRatingBreakdownDialog(context, 7.8),
            child: const Text('Abrir'),
          ),
        ),
      ),
    ));

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();

    expect(find.text('Composição da Nota do App'), findsOneWidget);
    expect(find.text('Sua Nota Atual: 7.8'), findsOneWidget);

    await tester.tap(find.text('Entendi'));
    await tester.pumpAndSettle();
    expect(find.text('Composição da Nota do App'), findsNothing);
  });
}
