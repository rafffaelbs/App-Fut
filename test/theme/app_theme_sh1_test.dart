import 'dart:math' as math;

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/constants/cosmetic_effects.dart';
import 'package:app_do_fut/models/cosmetic_effect.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/services/theme_manager.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/widgets/shared/stars_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

double _contrastRatio(Color a, Color b) {
  final l1 = a.computeLuminance();
  final l2 = b.computeLuminance();
  final lighter = math.max(l1, l2);
  final darker = math.min(l1, l2);
  return (lighter + 0.05) / (darker + 0.05);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    ThemeManager.instance.resetForTest();
  });

  group('SH1 — Motor de Temas (24 combinações)', () {
    test('gera todas as 24 combinações com tokens e contraste >= 4.5:1', () {
      var count = 0;
      for (final style in AppStyle.values) {
        for (final color in AppThemeColor.values) {
          for (final mode in [ThemeMode.dark, ThemeMode.light]) {
            count++;
            final selection = AppThemeSelection(
              style: style,
              color: color,
              mode: mode,
            );
            final theme = AppTheme.build(selection);
            final tokens = theme.extension<AppThemeTokens>();
            expect(tokens, isNotNull, reason: 'Tokens ausentes em $selection');
            expect(tokens!.style, style);
            expect(tokens.themeColor, color);
            expect(
              theme.brightness,
              mode == ThemeMode.dark ? Brightness.dark : Brightness.light,
            );

            // Contraste mínimo >= 4.5:1 para leitura confortável.
            expect(
              _contrastRatio(tokens.textPrimary, tokens.bg),
              greaterThanOrEqualTo(4.5),
              reason: 'textPrimary vs bg em $selection',
            );
            expect(
              _contrastRatio(tokens.textPrimary, tokens.surface),
              greaterThanOrEqualTo(4.5),
              reason: 'textPrimary vs surface em $selection',
            );
            expect(
              _contrastRatio(tokens.textMuted, tokens.surface),
              greaterThanOrEqualTo(4.5),
              reason: 'textMuted vs surface em $selection',
            );
            expect(
              _contrastRatio(tokens.accentText, tokens.accentSoft),
              greaterThanOrEqualTo(4.5),
              reason: 'accentText vs accentSoft em $selection',
            );
            expect(
              _contrastRatio(tokens.onAccent, tokens.accent),
              greaterThanOrEqualTo(4.5),
              reason: 'onAccent vs accent em $selection',
            );
            if (tokens.headerBg != Colors.transparent &&
                tokens.headerGradient == null) {
              expect(
                _contrastRatio(tokens.headerText, tokens.headerBg),
                greaterThanOrEqualTo(4.5),
                reason: 'headerText vs headerBg em $selection',
              );
            }
          }
        }
      }
      expect(count, 24);
    });

    test('vermelho do tema é distinto do vermelho de erro', () {
      for (final mode in [ThemeMode.dark, ThemeMode.light]) {
        final tokens = AppThemeTokens.fromSelection(
          AppThemeSelection(
            style: AppStyle.sumula,
            color: AppThemeColor.vermelho,
            mode: mode,
          ),
        );
        expect(tokens.accent, isNot(equals(tokens.error)));
        // Garante diferença clara de matiz (hue).
        final accentHue = HSLColor.fromColor(tokens.accent).hue;
        final errorHue = HSLColor.fromColor(tokens.error).hue;
        final diff = (accentHue - errorHue).abs();
        final circularDiff = diff > 180 ? 360 - diff : diff;
        expect(circularDiff, greaterThanOrEqualTo(10));
      }
    });

    test('Peladex padrão é verde e não usa azul', () {
      const pub = AppThemeSelection.publicDefault;
      expect(pub.color, AppThemeColor.verde);
      expect(pub.style, AppStyle.sumula);
      expect(pub.mode, ThemeMode.dark);

      final theme = AppTheme.build(pub);
      final tokens = theme.extension<AppThemeTokens>()!;
      expect(tokens.accent, AppThemeColor.verde.palette.main);
      expect(theme.colorScheme.primary, AppThemeColor.verde.palette.main);
      expect(tokens.accent, isNot(equals(AppThemeColor.azul.palette.main)));
    });

    test('ThemeManager persiste estilo, cor e modo no SharedPreferences',
        () async {
      await ThemeManager.instance.init(
        defaultSelection: AppThemeSelection.personalDefault,
      );
      expect(ThemeManager.instance.current, AppThemeSelection.personalDefault);

      await ThemeManager.instance.setStyle(AppStyle.varzea);
      await ThemeManager.instance.setColor(AppThemeColor.vermelho);
      await ThemeManager.instance.setMode(ThemeMode.light);

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(ThemePrefsKeys.style), 'varzea');
      expect(prefs.getString(ThemePrefsKeys.color), 'vermelho');
      expect(prefs.getString(ThemePrefsKeys.mode), 'light');

      // Simula fechar e abrir o app
      ThemeManager.instance.resetForTest(
        defaultSelection: AppThemeSelection.personalDefault,
      );
      await ThemeManager.instance.init(
        defaultSelection: AppThemeSelection.personalDefault,
      );
      expect(
        ThemeManager.instance.current,
        const AppThemeSelection(
          style: AppStyle.varzea,
          color: AppThemeColor.vermelho,
          mode: ThemeMode.light,
        ),
      );
    });

    test('web_readonly usa tema fixo Súmula Azul Escuro', () {
      expect(AppThemeSelection.webFixed, AppThemeSelection.personalDefault);
    });

    testWidgets('SettingsScreen permite trocar Estilo, Cor e Modo ao vivo',
        (tester) async {
      setupTestAppServices(features: const AppFeatures.personal());

      await ThemeManager.instance.init(
        defaultSelection: AppThemeSelection.personalDefault,
      );

      await tester.pumpWidget(
        ValueListenableBuilder<AppThemeSelection>(
          valueListenable: ThemeManager.instance.listenable,
          builder: (context, selection, _) {
            return MaterialApp(
              theme: AppTheme.build(selection),
              home: const SettingsScreen(groupId: 'g1', isAdmin: false),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('APARÊNCIA'),
        300,
        scrollable: scrollable,
      );
      expect(find.text('APARÊNCIA'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Claro'),
        150,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.text('Claro'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Claro'));
      await tester.pumpAndSettle();
      expect(ThemeManager.instance.current.mode, ThemeMode.light);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('theme_color_verde')),
        150,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('theme_color_verde')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme_color_verde')));
      await tester.pumpAndSettle();
      expect(ThemeManager.instance.current.color, AppThemeColor.verde);

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('theme_style_estadio')),
        150,
        scrollable: scrollable,
      );
      await tester.ensureVisible(find.byKey(const ValueKey('theme_style_estadio')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('theme_style_estadio')));
      await tester.pumpAndSettle();
      expect(ThemeManager.instance.current.style, AppStyle.estadio);

      final ctx = tester.element(find.byType(SettingsScreen));
      expect(Theme.of(ctx).brightness, Brightness.light);
      expect(ctx.appTokens.themeColor, AppThemeColor.verde);
      expect(ctx.appTokens.style, AppStyle.estadio);
    });
  });

  group('Onda 3 (@base) — Tokens, NavigationBar e Contraste Gold', () {
    test('COM-01: NavigationBar e BottomNavigationBar exibem rótulos sempre',
        () {
      for (final style in AppStyle.values) {
        final theme = AppTheme.build(
          AppThemeSelection(
            style: style,
            color: AppThemeColor.azul,
            mode: ThemeMode.dark,
          ),
        );
        expect(
          theme.navigationBarTheme.labelBehavior,
          NavigationDestinationLabelBehavior.alwaysShow,
        );
        expect(
          theme.bottomNavigationBarTheme.type,
          BottomNavigationBarType.fixed,
        );
        expect(theme.bottomNavigationBarTheme.showSelectedLabels, isTrue);
        expect(theme.bottomNavigationBarTheme.showUnselectedLabels, isTrue);
      }
    });

    test('COM-05: ratingPillRadius é 0 no Várzea e 6 nos demais estilos', () {
      for (final style in AppStyle.values) {
        final tokens = AppThemeTokens.fromSelection(
          AppThemeSelection(
            style: style,
            color: AppThemeColor.azul,
            mode: ThemeMode.dark,
          ),
        );
        expect(
          tokens.ratingPillRadius,
          style == AppStyle.varzea ? 0.0 : 6.0,
          reason: 'ratingPillRadius incorreto em ${style.id}',
        );
      }
    });

    test('ES-03: formatTitle respeita headerUppercase por estilo', () {
      final sumula = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.sumula,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );
      final estadio = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.estadio,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );
      final suave = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.suave,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );
      final varzea = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.varzea,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );

      expect(sumula.formatTitle('Pelada #18'), 'Pelada #18');
      expect(suave.formatTitle('Pelada #18'), 'Pelada #18');
      expect(estadio.formatTitle('Pelada #18'), 'PELADA #18');
      expect(varzea.formatTitle('Pelada #18'), 'PELADA #18');
    });

    test('ES-01: efeito gold e estrela no modo claro têm contraste >= 4.5:1',
        () {
      final goldDef = cosmeticEffectDef(CosmeticEffect.gold)!;
      final lightColors = goldDef.nameColorsFor(Brightness.light);
      final darkColors = goldDef.nameColorsFor(Brightness.dark);

      // Modo escuro preserva o dourado brilhante original.
      expect(darkColors, goldDef.nameColors);
      expect(lightColors, isNot(equals(darkColors)));

      // Fundos claros de referência: Suave Claro (#F8FAFC) e Várzea Claro (#F6F0E1).
      const lightBackgrounds = [
        Color(0xFFF8FAFC),
        Color(0xFFF6F0E1),
        Color(0xFFFFFFFF),
        Color(0xFFFFFAF0),
      ];

      for (final bg in lightBackgrounds) {
        for (final fg in lightColors) {
          expect(
            _contrastRatio(fg, bg),
            greaterThanOrEqualTo(4.5),
            reason: 'Gold claro $fg sobre $bg abaixo de 4.5:1',
          );
        }
        expect(
          _contrastRatio(StarsBadge.lightModeColor, bg),
          greaterThanOrEqualTo(4.5),
          reason: 'StarsBadge claro sobre $bg abaixo de 4.5:1',
        );
      }
    });
  });
}
