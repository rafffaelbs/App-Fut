import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/screens/action_logs_screen.dart';
import 'package:app_do_fut/screens/welcome_theme_screen.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import 'package:app_do_fut/widgets/shared/subtle_entrance.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  test('WelcomeStore não mostra boas-vindas se já há tema salvo', () async {
    SharedPreferences.setMockInitialValues({'app_theme_style_v1': 'sumula'});
    expect(await WelcomeStore.shouldShowWelcome(), isFalse);
  });

  test('WelcomeStore mostra uma vez para quem nunca usou o app', () async {
    expect(await WelcomeStore.shouldShowWelcome(), isTrue);
    await WelcomeStore.markSeen();
    expect(await WelcomeStore.shouldShowWelcome(), isFalse);
  });

  testWidgets('SubtleEntrance respeita disableAnimations', (tester) async {
    await tester.pumpWidget(
      const MediaQuery(
        data: MediaQueryData(disableAnimations: true),
        child: MaterialApp(
          home: Scaffold(
            body: SubtleEntrance(child: Text('Conteúdo')),
          ),
        ),
      ),
    );
    expect(find.text('Conteúdo'), findsOneWidget);
    expect(
      find.descendant(
        of: find.byType(SubtleEntrance),
        matching: find.byType(FadeTransition),
      ),
      findsNothing,
    );
  });

  testWidgets('WelcomeThemeScreen atende diretrizes de toque 48dp e fonte 130% (a11y)', (tester) async {
    var continued = false;
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MediaQuery(
        data: const MediaQueryData(textScaler: TextScaler.linear(1.3)),
        child: MaterialApp(
          theme: ThemeData.dark(),
          home: WelcomeThemeScreen(onContinue: () => continued = true),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();
    expect(continued, isTrue);
    handle.dispose();
  });

  testWidgets('ActionLogsScreen atende diretrizes de toque (a11y)', (tester) async {
    setupTestAppServices(features: const AppFeatures.personal());
    final handle = tester.ensureSemantics();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const ActionLogsScreen(groupId: 'g1'),
      ),
    );
    await tester.pumpAndSettle();

    await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
    handle.dispose();
  });
}
