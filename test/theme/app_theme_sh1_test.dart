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

  group('SH1 + Onda 1 — Motor de Temas (98 combinações)', () {
    test('gera todas as 98 combinações com tokens e contraste >= 4.5:1', () {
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

            // Para superfícies translúcidas (ex.: Vidro), compõe sobre o fundo.
            final effectiveSurface =
                Color.alphaBlend(tokens.surface, tokens.bg);

            // Contraste mínimo >= 4.5:1 para leitura confortável.
            expect(
              _contrastRatio(tokens.textPrimary, tokens.bg),
              greaterThanOrEqualTo(4.5),
              reason: 'textPrimary vs bg em $selection',
            );
            expect(
              _contrastRatio(tokens.textPrimary, effectiveSurface),
              greaterThanOrEqualTo(4.5),
              reason: 'textPrimary vs surface em $selection',
            );
            expect(
              _contrastRatio(tokens.textMuted, effectiveSurface),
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

            // No Vidro, valida contraste sobre os pontos mais intensos do degradê.
            if (style == AppStyle.vidro) {
              final p = color.palette;
              final dark = mode == ThemeMode.dark;
              final blobAlpha = dark ? 0.34 : 0.24;
              for (final spotColor in [p.main, dark ? p.deep : p.light]) {
                final spotBg = Color.alphaBlend(
                  spotColor.withValues(alpha: blobAlpha),
                  tokens.bg,
                );
                final glassOverSpot =
                    Color.alphaBlend(tokens.surface, spotBg);
                expect(
                  _contrastRatio(tokens.textPrimary, glassOverSpot),
                  greaterThanOrEqualTo(4.5),
                  reason: 'Vidro textPrimary sobre mancha em $selection',
                );
                expect(
                  _contrastRatio(tokens.textMuted, glassOverSpot),
                  greaterThanOrEqualTo(4.5),
                  reason: 'Vidro textMuted sobre mancha em $selection',
                );
              }
            }
          }
        }
      }
      expect(count, 98);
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

    test('COM-05: ratingPillRadius é 0 no Várzea, 2 no Jornal e 6 nos demais', () {
      for (final style in AppStyle.values) {
        final tokens = AppThemeTokens.fromSelection(
          AppThemeSelection(
            style: style,
            color: AppThemeColor.azul,
            mode: ThemeMode.dark,
          ),
        );
        final expected = switch (style) {
          AppStyle.varzea => 0.0,
          AppStyle.jornal => 2.0,
          _ => 6.0,
        };
        expect(
          tokens.ratingPillRadius,
          expected,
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

  group('Onda 1 / 1B / 1C / 1D — 4 cores e 3 estilos novos', () {
    test('4 cores novas têm paletas corretas', () {
      expect(AppThemeColor.pretoBranco.id, 'preto_branco');
      expect(AppThemeColor.pretoBranco.palette.main, const Color(0xFF111827));
      expect(AppThemeColor.pretoBranco.palette.deep, const Color(0xFF000000));
      expect(AppThemeColor.pretoBranco.palette.light, const Color(0xFFF1F5F9));
      expect(AppThemeColor.pretoBranco.palette.pale, const Color(0xFFE5E7EB));
      expect(AppThemeColor.pretoBranco.palette.ink, const Color(0xFF2A303B));

      expect(AppThemeColor.petroleo.palette.main, const Color(0xFF0E7490));
      expect(AppThemeColor.petroleo.palette.deep, const Color(0xFF155E75));
      expect(AppThemeColor.petroleo.palette.light, const Color(0xFF67E8F9));
      expect(AppThemeColor.petroleo.palette.pale, const Color(0xFFCFFAFE));
      expect(AppThemeColor.petroleo.palette.ink, const Color(0xFF083344));

      expect(AppThemeColor.dourado.palette.main, const Color(0xFF7C5E0A));
      expect(AppThemeColor.dourado.palette.deep, const Color(0xFF5C4505));
      expect(AppThemeColor.dourado.palette.light, const Color(0xFFFCD34D));
      expect(AppThemeColor.dourado.palette.pale, const Color(0xFFFBF0C4));
      expect(AppThemeColor.dourado.palette.ink, const Color(0xFF332704));

      expect(AppThemeColor.laranja.palette.main, const Color(0xFFC2410C));
      expect(AppThemeColor.laranja.palette.deep, const Color(0xFF9A3412));
      expect(AppThemeColor.laranja.palette.light, const Color(0xFFFDBA74));
      expect(AppThemeColor.laranja.palette.pale, const Color(0xFFFFEDD5));
      expect(AppThemeColor.laranja.palette.ink, const Color(0xFF431407));
    });

    test('Preto e branco no modo escuro inverte accent/onAccent e mantém cabeçalho #111827', () {
      final sumulaDark = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.sumula,
          color: AppThemeColor.pretoBranco,
          mode: ThemeMode.dark,
        ),
      );
      expect(sumulaDark.accent, const Color(0xFFF1F5F9));
      expect(sumulaDark.onAccent, const Color(0xFF0F172A));

      final estadioDark = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.estadio,
          color: AppThemeColor.pretoBranco,
          mode: ThemeMode.dark,
        ),
      );
      expect(estadioDark.headerBg, const Color(0xFF111827));
      expect(estadioDark.headerText, const Color(0xFFFFFFFF));
      expect(
        (estadioDark.accentGradient as LinearGradient).colors,
        const [Color(0xFFF1F5F9), Color(0xFFCBD5E1)],
      );

      for (final style in [
        AppStyle.estadio,
        AppStyle.varzea,
        AppStyle.figurinha,
      ]) {
        for (final mode in [ThemeMode.dark, ThemeMode.light]) {
          final tokens = AppThemeTokens.fromSelection(
            AppThemeSelection(
              style: style,
              color: AppThemeColor.pretoBranco,
              mode: mode,
            ),
          );
          expect(tokens.headerBg, const Color(0xFF111827));
          expect(tokens.headerText, const Color(0xFFFFFFFF));
        }
      }
    });

    test('Figurinha aplica tokens de álbum com moldura branca', () {
      final light = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.figurinha,
          color: AppThemeColor.azul,
          mode: ThemeMode.light,
        ),
      );
      expect(light.bg, const Color(0xFFECE5D6));
      expect(light.surface, const Color(0xFFFFFFFF));
      expect(light.border, const Color(0xFFD6CCB5));
      expect(light.headerBorderWidth, 6.0);
      expect(light.headerBorderColor, const Color(0xFFFFFFFF));
      expect(light.headerBottomRadius, 18.0);
      expect(light.cardRadius, 10.0);
      expect(light.controlRadius, 10.0);
      expect(light.podiumFrameWidth, 5.0);
      expect(light.podiumFrameColor, const Color(0xFFFFFFFF));
      expect(light.displayFontFamily, 'Baloo 2');
      expect(light.bodyFontFamily, 'Nunito Sans');
      expect(light.highlightFirstPodium, isTrue);

      final dark = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.figurinha,
          color: AppThemeColor.azul,
          mode: ThemeMode.dark,
        ),
      );
      expect(dark.bg, const Color(0xFF191B22));
      expect(dark.surface, const Color(0xFF252833));
      expect(dark.border, const Color(0xFF3A3F4F));
      expect(dark.podiumFrameColor, const Color(0xFFE8E4DA));
    });

    test('Jornal aplica tokens editoriais sem caixas e sem sombra', () {
      final light = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.jornal,
          color: AppThemeColor.laranja,
          mode: ThemeMode.light,
        ),
      );
      expect(light.bg, const Color(0xFFFBFBF8));
      expect(light.surface, light.bg);
      expect(light.textPrimary, const Color(0xFF161616));
      expect(light.textMuted, const Color(0xFF4A4A4A));
      expect(light.cardRadius, 0.0);
      expect(light.controlRadius, 0.0);
      expect(light.ratingPillRadius, 2.0);
      expect(light.cardShadow, isEmpty);
      expect(light.headerBg, light.bg);
      expect(light.headerBorderWidth, 6.0);
      expect(light.displayFontFamily, 'Source Serif 4');
      expect(light.bodyFontFamily, 'Source Serif 4');
      expect(light.highlightFirstPodium, isTrue);
    });

    test('Vidro aplica tokens translúcidos sem backdrop em cartões', () {
      final light = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.vidro,
          color: AppThemeColor.petroleo,
          mode: ThemeMode.light,
        ),
      );
      expect(light.bg, const Color(0xFFE9EEF4));
      expect(light.surface, const Color(0x9EFFFFFF));
      expect(light.border, const Color(0xF2FFFFFF));
      expect(light.cardRadius, 18.0);
      expect(light.controlRadius, 14.0);
      expect(light.headerBg, Colors.transparent);
      expect(light.displayFontFamily, 'Plus Jakarta Sans');
      expect(light.bodyFontFamily, 'Plus Jakarta Sans');

      final dark = AppThemeTokens.fromSelection(
        const AppThemeSelection(
          style: AppStyle.vidro,
          color: AppThemeColor.dourado,
          mode: ThemeMode.dark,
        ),
      );
      expect(dark.bg, const Color(0xFF0A0F16));
      expect(dark.surface, const Color(0x17FFFFFF));
      expect(dark.border, const Color(0x2EFFFFFF));
    });
  });
}
