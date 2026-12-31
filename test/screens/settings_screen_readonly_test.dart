import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import '../helpers/test_app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SettingsScreen - entradas de gestão e modo somente leitura', () {
    const groupId = 'group-123';

    setUp(() {
      SharedPreferences.setMockInitialValues({});
    });

    testWidgets('com isReadOnly = true: NENHUMA entrada de gestão aparece (mesmo com isAdmin = true)', (tester) async {
      setupTestAppServices(
        features: const AppFeatures.webReadonly(),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsScreen(
            groupId: groupId,
            isAdmin: true,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Confirma que nenhuma entrada de gestão aparece
      expect(find.text('GRUPO'), findsNothing);
      expect(find.text('SEGURANÇA E DADOS'), findsNothing);
      expect(find.text('Gerenciamento de Customizáveis'), findsNothing);
      expect(find.text('Admin & Debug Cache'), findsNothing);
      expect(find.text('Gerenciar Membros'), findsNothing);
      expect(find.text('Gerenciar Temporadas'), findsNothing);
      expect(find.text('Solicitações de Entrada'), findsNothing);

      // Blocos Partida e Aparência continuam visíveis (C1)
      expect(find.text('PARTIDA'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.text('APARÊNCIA'),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.text('APARÊNCIA'), findsOneWidget);
    });

    testWidgets('com isReadOnly = false (personal) e isAdmin = true: entradas de gestão aparecem', (tester) async {
      setupTestAppServices(
        features: const AppFeatures.personal(),
      );

      tester.view.physicalSize = const Size(800, 4000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsScreen(
            groupId: groupId,
            isAdmin: true,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      // Entradas de gestão devem aparecer nos blocos Grupo e Segurança e dados (C1, T4-02)
      expect(find.text('GRUPO'), findsOneWidget);
      expect(find.text('Gerenciamento de Customizáveis'), findsOneWidget);
      expect(find.text('Gerenciar Membros'), findsOneWidget);
      expect(find.text('Gerenciar Temporadas'), findsOneWidget);
      expect(find.text('Solicitações de Entrada'), findsOneWidget);
      expect(find.text('SEGURANÇA E DADOS'), findsOneWidget);
      expect(find.text('Admin & Debug Cache'), findsOneWidget);
    });

    testWidgets('com isReadOnly = false (personal) e isAdmin = false: entradas de gestão NÃO aparecem', (tester) async {
      setupTestAppServices(
        features: const AppFeatures.personal(),
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: SettingsScreen(
            groupId: groupId,
            isAdmin: false,
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));

      expect(find.text('GRUPO'), findsNothing);
      expect(find.text('SEGURANÇA E DADOS'), findsNothing);
      expect(find.text('Gerenciamento de Customizáveis'), findsNothing);
      expect(find.text('Admin & Debug Cache'), findsNothing);
      expect(find.text('Gerenciar Membros'), findsNothing);
      expect(find.text('Gerenciar Temporadas'), findsNothing);
      expect(find.text('Solicitações de Entrada'), findsNothing);
    });
  });
}
