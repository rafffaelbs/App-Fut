import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/utils/constants.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

Future<void> _pumpSettings(
  WidgetTester tester, {
  AppFeatures features = const AppFeatures.personal(),
  bool isAdmin = false,
}) async {
  setupTestAppServices(features: features);
  await tester.pumpWidget(
    MaterialApp(
      home: SettingsScreen(groupId: 'group-123', isAdmin: isAdmin),
    ),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 50));
}

SwitchListTile _findSwitchByTitle(WidgetTester tester, String title) {
  final finder = find.widgetWithText(SwitchListTile, title);
  expect(finder, findsOneWidget);
  return tester.widget<SwitchListTile>(finder);
}

Future<void> _scrollToTitle(WidgetTester tester, String title) async {
  await tester.scrollUntilVisible(
    find.text(title),
    200,
    scrollable: find.byType(Scrollable).first,
  );
  await tester.pump();
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsScreen - padrões R3 e painel de ajuda R4', () {
    test('constantes padrão estão desligadas', () {
      expect(kDefaultRequireGk, isFalse);
      expect(kDefaultQueueBalanceEnabled, isFalse);
    });

    testWidgets(
      'sem chaves gravadas: goleiro obrigatório e fila equilibrada ficam desligados',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await _pumpSettings(tester);

        await _scrollToTitle(tester, 'Obrigatoriedade de Goleiro');
        final gkSwitch =
            _findSwitchByTitle(tester, 'Obrigatoriedade de Goleiro');
        expect(gkSwitch.value, isFalse);

        await _scrollToTitle(tester, 'Fila Equilibrada');
        final queueSwitch = _findSwitchByTitle(tester, 'Fila Equilibrada');
        expect(queueSwitch.value, isFalse);
      },
    );

    testWidgets(
      'com chaves gravadas: respeita exatamente os valores salvos',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'require_gk': true,
          kPrefQueueBalanceEnabled: true,
        });
        await _pumpSettings(tester);

        await _scrollToTitle(tester, 'Obrigatoriedade de Goleiro');
        expect(
          _findSwitchByTitle(tester, 'Obrigatoriedade de Goleiro').value,
          isTrue,
        );

        await _scrollToTitle(tester, 'Fila Equilibrada');
        expect(
          _findSwitchByTitle(tester, 'Fila Equilibrada').value,
          isTrue,
        );
      },
    );

    testWidgets(
      'com chaves gravadas mistas: preserva cada valor individualmente',
      (tester) async {
        SharedPreferences.setMockInitialValues({
          'require_gk': true,
          kPrefQueueBalanceEnabled: false,
        });
        await _pumpSettings(tester);

        await _scrollToTitle(tester, 'Obrigatoriedade de Goleiro');
        expect(
          _findSwitchByTitle(tester, 'Obrigatoriedade de Goleiro').value,
          isTrue,
        );

        await _scrollToTitle(tester, 'Fila Equilibrada');
        expect(
          _findSwitchByTitle(tester, 'Fila Equilibrada').value,
          isFalse,
        );
      },
    );

    testWidgets(
      'ícone de ajuda abre painel com resumo sem backup quando hasDbExportImport = false',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        await _pumpSettings(
          tester,
          features: const AppFeatures.personal(),
          isAdmin: true,
        );

        final helpButton = find.byKey(const ValueKey('settings_help_button'));
        expect(helpButton, findsOneWidget);

        await tester.tap(helpButton);
        await tester.pumpAndSettle();

        expect(find.text('Resumo das Configurações'), findsOneWidget);
        expect(find.text('Obrigatoriedade de Goleiro'), findsWidgets);
        expect(find.text('Fila Equilibrada'), findsWidgets);
        expect(find.text('Uniformes dos Times'), findsOneWidget);
        expect(find.text('Backup do Banco (.db)'), findsNothing);

        await tester.tap(find.text('Entendi'));
        await tester.pumpAndSettle();
        expect(find.text('Resumo das Configurações'), findsNothing);
      },
    );

    testWidgets(
      'painel de ajuda inclui backup quando hasDbExportImport = true',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        const featuresWithBackup = AppFeatures(
          hasAuth: false,
          hasMembershipManagement: false,
          hasCosmetics: false,
          hasGoalSounds: false,
          hasAuditLog: false,
          hasCloudDraftSync: false,
          hasAdminDebug: false,
          hasDbExportImport: true,
          isReadOnly: false,
          useLocalizedCardLabels: true,
        );
        await _pumpSettings(tester, features: featuresWithBackup);

        await tester.tap(find.byKey(const ValueKey('settings_help_button')));
        await tester.pumpAndSettle();

        expect(find.text('Resumo das Configurações'), findsOneWidget);
        expect(find.text('Backup do Banco (.db)'), findsOneWidget);
      },
    );
  });
}
