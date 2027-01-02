import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/data/supabase/supabase_auth_service.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';

import '../../helpers/test_app_services.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      WelcomeStore.prefsKey: true,
    });
  });

  testWidgets(
    'AuthRetryableFetchException no stream não mostra SnackBar; identity_already_exists mostra',
    (tester) async {
      final rawController = StreamController<AuthState>.broadcast();
      addTearDown(rawController.close);

      final client = SupabaseClient(
        'https://example.supabase.co',
        'anon-key',
        authOptions: const AuthClientOptions(autoRefreshToken: false),
      );
      final auth = SupabaseAuthService(
        client: client,
        authStateStreamOverride: rawController.stream,
      );

      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.darkTheme,
          home: const AuthGate(),
        ),
      );
      await tester.pumpAndSettle();

      // 1) Falha de rede ao renovar sessão -> ignorada, sem SnackBar
      rawController.addError(
        AuthRetryableFetchException(
          message: 'SocketException: Failed host lookup',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);

      // 2) Erro do retorno OAuth do Google -> traduzido e exibido em SnackBar
      rawController.addError(const AuthException('identity_already_exists'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Essa conta Google já está em outro cadastro. Fale com o organizador.',
        ),
        findsOneWidget,
      );
    },
  );
}
