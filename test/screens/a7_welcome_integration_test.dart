import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/main_public.dart';
import 'package:app_do_fut/widgets/shared/app_appearance_section.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

void main() {
  testWidgets('A7: PublicWelcomeScreen exibe AppAppearanceSection (escolha de tema)', (tester) async {
    SharedPreferences.setMockInitialValues({});
    setupTestAppServices(features: const AppFeatures.public());

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: PublicWelcomeScreen(onGroupCreated: (_) {}),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(AppAppearanceSection), findsOneWidget);
  });

  testWidgets('A7: HomePage no pessoal abre WelcomeThemeScreen no primeiro uso e não reabre depois', (tester) async {
    SharedPreferences.setMockInitialValues({});
    setupTestAppServices(features: const AppFeatures.personal());

    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        home: const HomePage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Escolha o visual do app'), findsOneWidget);
    await tester.tap(find.text('Pular'));
    await tester.pumpAndSettle();
    expect(find.text('Escolha o visual do app'), findsNothing);
  });
}
