import 'package:app_do_fut/models/team_style.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/match/match_tab.dart';
import 'package:app_do_fut/widgets/shared/app_page_header.dart';
import 'package:app_do_fut/widgets/shared/app_podium_card.dart';
import 'package:app_do_fut/widgets/shared/app_theme_background.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = l1 > l2 ? l1 : l2;
  final darker = l1 > l2 ? l2 : l1;
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  group('Polimento P0/P1 — contraste, fundo e cabeçalho', () {
    testWidgets(
      'AppPodiumCard usa tokens.accentGradient em preto_branco estadio escuro (contraste >= 4.5)',
      (tester) async {
        const selection = AppThemeSelection(
          style: AppStyle.estadio,
          color: AppThemeColor.pretoBranco,
          mode: ThemeMode.dark,
        );
        final tokens = AppThemeTokens.fromSelection(selection);
        final expectedGradient = tokens.accentGradient as LinearGradient;

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(selection),
            home: const Scaffold(
              body: AppPodiumCard(
                place: 1,
                name: 'Enzo',
                score: '9.2',
              ),
            ),
          ),
        );

        final container = tester.widget<Container>(
          find.descendant(
            of: find.byType(AppPodiumCard),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is Container &&
                  w.decoration is BoxDecoration &&
                  (w.decoration as BoxDecoration).gradient != null,
            ),
          ),
        );
        final decoration = container.decoration as BoxDecoration;
        final gradient = decoration.gradient as LinearGradient;
        expect(gradient.colors, expectedGradient.colors);

        for (final stop in gradient.colors) {
          expect(
            _contrastRatio(tokens.onAccent, stop),
            greaterThanOrEqualTo(4.5),
            reason: 'onAccent precisa ter contraste >= 4.5 sobre $stop',
          );
        }
      },
    );

    testWidgets(
      'GoalScorersBar garante texto legível para Time Branco no modo claro',
      (tester) async {
        const selection = AppThemeSelection(
          style: AppStyle.figurinha,
          color: AppThemeColor.azul,
          mode: ThemeMode.light,
        );
        final tokens = AppThemeTokens.fromSelection(selection);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(selection),
            home: const Scaffold(
              body: GoalScorersBar(
                matchEvents: [
                  {
                    'type': 'goal',
                    'team': 'Branco',
                    'player': 'Lucas',
                    'time': "03'",
                  },
                ],
                leftStyle: TeamStyle(TeamKit.shirt, TeamColor.red),
                rightStyle: TeamStyle(TeamKit.shirt, TeamColor.white),
              ),
            ),
          ),
        );

        final text = tester.widget<Text>(find.text("⚽ Lucas (03')"));
        expect(
          _contrastRatio(text.style!.color!, tokens.surface),
          greaterThanOrEqualTo(4.5),
        );
      },
    );

    testWidgets(
      'GoalScorersBar garante texto legível para Time Preto no modo escuro',
      (tester) async {
        const selection = AppThemeSelection(
          style: AppStyle.sumula,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        );
        final tokens = AppThemeTokens.fromSelection(selection);

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(selection),
            home: const Scaffold(
              body: GoalScorersBar(
                matchEvents: [
                  {
                    'type': 'goal',
                    'team': 'Vermelho',
                    'player': 'Pedro',
                    'time': "05'",
                  },
                ],
                leftStyle: TeamStyle(TeamKit.shirt, TeamColor.black),
                rightStyle: TeamStyle(TeamKit.shirt, TeamColor.white),
              ),
            ),
          ),
        );

        final text = tester.widget<Text>(find.text("⚽ Pedro (05')"));
        expect(
          _contrastRatio(text.style!.color!, tokens.surface),
          greaterThanOrEqualTo(4.5),
        );
      },
    );

    test(
      'BottomNavigationBarTheme usa tokens.accentText em todas as combinações',
      () {
        for (final style in AppStyle.values) {
          for (final color in AppThemeColor.values) {
            for (final mode in [ThemeMode.dark, ThemeMode.light]) {
              final selection = AppThemeSelection(
                style: style,
                color: color,
                mode: mode,
              );
              final tokens = AppThemeTokens.fromSelection(selection);
              final theme = AppTheme.build(selection);
              expect(
                theme.bottomNavigationBarTheme.selectedItemColor,
                tokens.accentText,
                reason: '$selection',
              );
            }
          }
        }
      },
    );

    testWidgets(
      'AppThemeBackground renderiza CustomPaint no Vidro (inclusive preto_branco escuro)',
      (tester) async {
        const selection = AppThemeSelection(
          style: AppStyle.vidro,
          color: AppThemeColor.pretoBranco,
          mode: ThemeMode.dark,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.build(selection),
            home: const Scaffold(
              body: AppThemeBackground(
                child: Center(child: Text('Conteúdo')),
              ),
            ),
          ),
        );

        expect(
          find.descendant(
            of: find.byType(AppThemeBackground),
            matching: find.byType(CustomPaint),
          ),
          findsOneWidget,
        );
        expect(find.text('Conteúdo'), findsOneWidget);
      },
    );

    test('helpers de AppBar retornam forma/faixa corretas para Figurinha e Jornal', () {
      final figurinha = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.figurinha,
          color: AppThemeColor.azul,
          mode: ThemeMode.light,
        ),
      );
      expect(appHeaderShape(figurinha), isA<RoundedRectangleBorder>());
      expect(
        appHeaderBottomPreferredSize(figurinha)?.preferredSize.height,
        6.0,
      );

      final jornal = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.jornal,
          color: AppThemeColor.azul,
          mode: ThemeMode.light,
        ),
      );
      expect(appHeaderShape(jornal), isNull);
      expect(appHeaderBottomPreferredSize(jornal)?.preferredSize.height, 6.0);
    });
  });
}
