import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/models/cosmetic_effect.dart';
import 'package:app_do_fut/theme/neutral_theme.dart';
import 'package:app_do_fut/utils/attribute_labels.dart';
import 'package:app_do_fut/utils/cosmetic_resolver.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:app_do_fut/widgets/player/fifa_card.dart';
import 'package:app_do_fut/widgets/shared/cosmetic_frame.dart';
import 'package:app_do_fut/widgets/shared/player_avatar_frame.dart';
import 'package:app_do_fut/widgets/shared/stars_badge.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import '../helpers/test_app_services.dart';

void main() {
  group('attributeLabel (antes de inicializar AppServices)', () {
    test('faz fallback seguro para kAttributeLabels sem AppServices inicializado', () {
      expect(AppServices.isInitialized, isFalse);
      for (final key in kAttributeKeys) {
        expect(attributeLabel(key), equals(kAttributeLabels[key]));
      }
    });

    test('parâmetro localized sobrescreve comportamento padrão', () {
      expect(attributeLabel('pac', localized: true), 'RIT');
      expect(attributeLabel('sho', localized: true), 'FIN');
      expect(attributeLabel('pas', localized: true), 'PAS');
      expect(attributeLabel('dri', localized: true), 'DRI');
      expect(attributeLabel('def', localized: true), 'DEF');
      expect(attributeLabel('phy', localized: true), 'FIS');

      expect(attributeLabel('pac', localized: false), 'PAC');
      expect(attributeLabel('sho', localized: false), 'SHO');
      expect(attributeLabel('phy', localized: false), 'PHY');
    });

    test('chave desconhecida faz fallback para uppercase', () {
      expect(attributeLabel('xyz', localized: false), 'XYZ');
      expect(attributeLabel('xyz', localized: true), 'XYZ');
    });
  });

  group('attributeLabel (via AppServices.instance.features)', () {
    test('AppFeatures.personal() mantém PAC/SHO/PAS/DRI/DEF/PHY', () {
      setupTestAppServices(features: const AppFeatures.personal());

      expect(attributeLabel('pac'), 'PAC');
      expect(attributeLabel('sho'), 'SHO');
      expect(attributeLabel('pas'), 'PAS');
      expect(attributeLabel('dri'), 'DRI');
      expect(attributeLabel('def'), 'DEF');
      expect(attributeLabel('phy'), 'PHY');
    });

    test('AppFeatures.webReadonly() mantém PAC/SHO/PAS/DRI/DEF/PHY', () {
      setupTestAppServices(features: const AppFeatures.webReadonly());

      for (final key in kAttributeKeys) {
        expect(attributeLabel(key), equals(kAttributeLabels[key]));
      }
    });

    test('AppFeatures.public() retorna RIT/FIN/PAS/DRI/DEF/FIS', () {
      setupTestAppServices(features: const AppFeatures.public());

      expect(attributeLabel('pac'), 'RIT');
      expect(attributeLabel('sho'), 'FIN');
      expect(attributeLabel('pas'), 'PAS');
      expect(attributeLabel('dri'), 'DRI');
      expect(attributeLabel('def'), 'DEF');
      expect(attributeLabel('phy'), 'FIS');
    });
  });

  group('Cosméticos desligados com AppFeatures.public()', () {
    const fullCosmetics = PlayerCosmetics(
      goldenBall: true,
      nameEffect: CosmeticEffect.diamond,
      monthlyStars: 3,
    );

    test('resolveCosmetic mantém tudo intacto no personal', () {
      setupTestAppServices(features: const AppFeatures.personal());

      final resolved = resolveCosmetic(fullCosmetics);
      expect(resolved.frame, isNotNull);
      expect(resolved.frameSource, FrameSource.goldenBall);
      expect(resolved.stars, 3);
      expect(resolved.source.nameEffect, CosmeticEffect.diamond);
      expect(resolved.allowsGlow, isTrue);
    });

    test('resolveCosmetic zera cosméticos no public mesmo com dados preenchidos', () {
      setupTestAppServices(features: const AppFeatures.public());

      final resolved = resolveCosmetic(fullCosmetics);
      expect(resolved.frame, isNull);
      expect(resolved.frameSource, FrameSource.none);
      expect(resolved.stars, 0);
      expect(resolved.source.goldenBall, isFalse);
      expect(resolved.source.nameEffect, CosmeticEffect.none);
      expect(resolved.allowsGlow, isFalse);
    });

    testWidgets('FifaCard no public usa RIT/FIN/FIS e ignora frame cosmético', (tester) async {
      // Monta um frame cosmético pré-resolvido (como se viesse de outro estado)
      setupTestAppServices(features: const AppFeatures.personal());
      final preResolvedFrame = PlayerFrameInfo(resolveCosmetic(fullCosmetics));

      // Troca para public e renderiza o card
      setupTestAppServices(features: const AppFeatures.public());

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: FifaCard(
                name: 'Jogador Teste',
                overall: 86,
                attributes: const CommunityAttributes(
                  pac: 88,
                  sho: 84,
                  pas: 80,
                  dri: 85,
                  def: 70,
                  phy: 79,
                ),
                frame: preResolvedFrame,
              ),
            ),
          ),
        ),
      );

      expect(find.text('RIT'), findsOneWidget);
      expect(find.text('FIN'), findsOneWidget);
      expect(find.text('PAS'), findsOneWidget);
      expect(find.text('DRI'), findsOneWidget);
      expect(find.text('DEF'), findsOneWidget);
      expect(find.text('FIS'), findsOneWidget);
      expect(find.text('PAC'), findsNothing);
      expect(find.text('SHO'), findsNothing);
      expect(find.text('PHY'), findsNothing);
      expect(find.byType(CosmeticFrame), findsNothing);
      expect(find.byType(StarsBadge), findsNothing);
    });

    testWidgets('FifaCard no personal mantém PAC/SHO/PHY e cosméticos', (tester) async {
      setupTestAppServices(features: const AppFeatures.personal());
      final frame = PlayerFrameInfo(resolveCosmetic(fullCosmetics));

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: Center(
              child: FifaCard(
                name: 'Jogador Teste',
                overall: 86,
                attributes: const CommunityAttributes(
                  pac: 88,
                  sho: 84,
                  pas: 80,
                  dri: 85,
                  def: 70,
                  phy: 79,
                ),
                frame: frame,
              ),
            ),
          ),
        ),
      );

      expect(find.text('PAC'), findsOneWidget);
      expect(find.text('SHO'), findsOneWidget);
      expect(find.text('PHY'), findsOneWidget);
      expect(find.byType(CosmeticFrame), findsOneWidget);
      expect(find.byType(StarsBadge), findsOneWidget);
    });
  });

  group('NeutralTheme (Pelada Raiz)', () {
    test('configura tema escuro neutro Material 3 com fontes locais', () {
      final theme = NeutralTheme.dark;

      expect(NeutralTheme.appName, 'Pelada Raiz');
      expect(theme.brightness, Brightness.dark);
      expect(theme.useMaterial3, isTrue);
      expect(theme.scaffoldBackgroundColor, NeutralColors.background);
      expect(theme.colorScheme.primary, NeutralColors.primary);

      final numberStyle = NeutralTheme.number(fontSize: 18);
      expect(numberStyle.fontFamily, NeutralTheme.numberFont);
      expect(numberStyle.fontFeatures, NeutralTheme.tabularFigures);
    });
  });
}
