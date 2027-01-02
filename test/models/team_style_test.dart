import 'package:app_do_fut/models/team_style.dart';
import 'package:app_do_fut/services/team_style_manager.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/match/match_scoreboard.dart';
import 'package:app_do_fut/widgets/shared/team_kit_icon.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TeamStyleManager.instance.resetForTest();
  });

  test('padrão = camisa vermelha x camisa branca (visual antigo)', () {
    final m = TeamStyleManager.instance;
    expect(m.left.fullLabel, 'Time Vermelho');
    expect(m.right.fullLabel, 'Time Branco');
    expect(m.styleOf('Vermelho'), m.left);
    expect(m.styleOf('red'), m.left);
    expect(m.styleOf('Branco'), m.right);
    expect(m.styleOf('white'), m.right);
  });

  test('rótulos de cada uniforme', () {
    expect(const TeamStyle(TeamKit.vest, TeamColor.blue).shortLabel,
        'Colete Azul');
    expect(const TeamStyle(TeamKit.bare, TeamColor.red).fullLabel,
        'Time sem camisa');
    expect(const TeamStyle(TeamKit.plain, TeamColor.red).fullLabel,
        'Time sem colete');
    expect(const TeamStyle(TeamKit.shirt, TeamColor.green).abbr, 'VRD');

    expect(TeamKit.any.id, 'any');
    expect(TeamKit.any.label, 'Com camisa');
    expect(TeamKit.any.usesColor, isFalse);
    expect(const TeamStyle(TeamKit.any, TeamColor.red).shortLabel,
        'Com camisa');
    expect(const TeamStyle(TeamKit.any, TeamColor.white).fullLabel,
        'Time com camisa');
    expect(const TeamStyle(TeamKit.any, TeamColor.blue).abbr, 'C/C');
  });

  test('sem camisa e com camisa ignoram a cor ao comparar lados', () {
    const a = TeamStyle(TeamKit.bare, TeamColor.red);
    const b = TeamStyle(TeamKit.bare, TeamColor.blue);
    expect(a.sameLookAs(b), isTrue);

    const c = TeamStyle(TeamKit.any, TeamColor.red);
    const d = TeamStyle(TeamKit.any, TeamColor.blue);
    expect(c.sameLookAs(d), isTrue);
    expect(c.sameLookAs(const TeamStyle(TeamKit.plain, TeamColor.red)), isFalse);
    expect(c.sameLookAs(const TeamStyle(TeamKit.bare, TeamColor.red)), isFalse);
    expect(
      const TeamStyle(TeamKit.shirt, TeamColor.red)
          .sameLookAs(const TeamStyle(TeamKit.vest, TeamColor.red)),
      isFalse,
    );
  });

  test('encode/decode respeita a constraint ^[a-z]{1,10}:[a-z]{1,10}\$ do banco',
      () {
    final dbCheck = RegExp(r'^[a-z]{1,10}:[a-z]{1,10}$');
    for (final kit in TeamKit.values) {
      for (final color in TeamColor.values) {
        final original = TeamStyle(kit, color);
        final encoded = original.encode();
        expect(dbCheck.hasMatch(encoded), isTrue, reason: encoded);
        final decoded = TeamStyle.decode(
          encoded,
          fallback: TeamStyle.defaultLeft,
        );
        expect(decoded, original);
      }
    }
    expect(
      TeamStyle.decode('any:white', fallback: TeamStyle.defaultLeft),
      const TeamStyle(TeamKit.any, TeamColor.white),
    );
  });

  test('salva e recarrega; inverter lados troca os dois', () async {
    final m = TeamStyleManager.instance;
    await m.setLeft(const TeamStyle(TeamKit.vest, TeamColor.yellow));
    await m.setRight(const TeamStyle(TeamKit.bare, TeamColor.white));
    await m.swapSides();
    expect(m.left.kit, TeamKit.bare);
    expect(m.right.shortLabel, 'Colete Amarelo');

    m.resetForTest();
    await m.load();
    expect(m.left.kit, TeamKit.bare);
    expect(m.right.shortLabel, 'Colete Amarelo');

    await m.resetToDefault();
    expect(m.left, TeamStyle.defaultLeft);
    expect(m.right, TeamStyle.defaultRight);
  });

  test('valor salvo inválido volta ao padrão', () async {
    SharedPreferences.setMockInitialValues({
      TeamStyleManager.leftKey: 'lixo',
      TeamStyleManager.rightKey: 'x:y',
    });
    final m = TeamStyleManager.instance;
    await m.load();
    expect(m.left, TeamStyle.defaultLeft);
    expect(m.right, TeamStyle.defaultRight);
  });

  testWidgets('ícone desenha os 5 uniformes sem erro no claro e no escuro',
      (tester) async {
    for (final mode in [ThemeMode.light, ThemeMode.dark]) {
      final theme = AppTheme.build(
        AppThemeSelection(
          style: AppStyle.sumula,
          color: AppThemeColor.azul,
          mode: mode,
        ),
      );
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          body: Row(children: [
            for (final k in TeamKit.values)
              TeamKitIcon(style: TeamStyle(k, TeamColor.black), size: 40),
          ]),
        ),
      ));
      expect(find.byType(TeamKitIcon), findsNWidgets(TeamKit.values.length));
      final anyPainter = tester
          .widgetList<CustomPaint>(find.descendant(
            of: find.byType(TeamKitIcon),
            matching: find.byType(CustomPaint),
          ))
          .map((w) => w.painter)
          .whereType<TeamKitPainter>()
          .firstWhere((p) => p.style.kit == TeamKit.any);
      expect(anyPainter.outlineOverride, isNotNull);
      expect(anyPainter.style.color, isNot(Colors.transparent));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('placar exibe as 4 combinações de uniforme esperadas',
      (tester) async {
    const combos = <(TeamStyle, TeamStyle, String, String)>[
      (
        TeamStyle(TeamKit.any, TeamColor.red),
        TeamStyle(TeamKit.bare, TeamColor.white),
        'Com camisa',
        'Sem camisa',
      ),
      (
        TeamStyle(TeamKit.shirt, TeamColor.red),
        TeamStyle(TeamKit.shirt, TeamColor.white),
        'Vermelho',
        'Branco',
      ),
      (
        TeamStyle(TeamKit.vest, TeamColor.blue),
        TeamStyle(TeamKit.vest, TeamColor.red),
        'Colete Azul',
        'Colete Vermelho',
      ),
      (
        TeamStyle(TeamKit.vest, TeamColor.orange),
        TeamStyle(TeamKit.vest, TeamColor.yellow),
        'Colete Laranja',
        'Colete Amarelo',
      ),
    ];

    final theme = AppTheme.build(
      const AppThemeSelection(
        style: AppStyle.sumula,
        color: AppThemeColor.azul,
        mode: ThemeMode.dark,
      ),
    );

    for (final (left, right, leftLabel, rightLabel) in combos) {
      await TeamStyleManager.instance.setLeft(left);
      await TeamStyleManager.instance.setRight(right);
      await tester.pumpWidget(MaterialApp(
        theme: theme,
        home: Scaffold(
          body: MatchScoreboard(
            scoreRed: 1,
            scoreWhite: 0,
            redTeamRating: 7.5,
            whiteTeamRating: 7.2,
            timeString: '05:00',
            isMatchRunning: false,
            isOvertime: false,
            isReadyToStart: true,
            onUpdateScore: (_, _) {},
            onStart: () {},
            onPause: () {},
            onStop: () {},
          ),
        ),
      ));
      expect(find.text(leftLabel), findsOneWidget);
      expect(find.text(rightLabel), findsOneWidget);
      expect(find.byType(TeamKitIcon), findsNWidgets(2));
      expect(tester.takeException(), isNull);
    }
  });
}
