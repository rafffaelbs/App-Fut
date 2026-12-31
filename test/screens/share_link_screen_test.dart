import 'dart:async';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/constants/web_site_config.dart';
import 'package:app_do_fut/domain/repositories/share_link_repository.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/screens/share_link_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _FakeShareLinkRepository implements ShareLinkRepository {
  _FakeShareLinkRepository({
    this.token,
    this.nextRotatedToken = 'rotated-token-2',
    this.getTokenError,
    this.rotateError,
    this.revokeError,
    this.getTokenCompleter,
  });

  String? token;
  String nextRotatedToken;
  Object? getTokenError;
  Object? rotateError;
  Object? revokeError;
  Completer<String?>? getTokenCompleter;

  int getTokenCalls = 0;
  int rotateCalls = 0;
  int revokeCalls = 0;
  String? lastGroupId;

  @override
  Future<String?> getToken(String groupId) async {
    getTokenCalls++;
    lastGroupId = groupId;
    if (getTokenCompleter != null) {
      return getTokenCompleter!.future;
    }
    if (getTokenError != null) throw getTokenError!;
    return token;
  }

  @override
  Future<String> rotate(String groupId) async {
    rotateCalls++;
    lastGroupId = groupId;
    if (rotateError != null) throw rotateError!;
    token = nextRotatedToken;
    return nextRotatedToken;
  }

  @override
  Future<void> revoke(String groupId) async {
    revokeCalls++;
    lastGroupId = groupId;
    if (revokeError != null) throw revokeError!;
    token = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupId = 'group-share-1';

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('ShareLinkScreen', () {
    testWidgets('exibe indicador de carregamento enquanto consulta token', (tester) async {
      final completer = Completer<String?>();
      final fakeRepo = _FakeShareLinkRepository(getTokenCompleter: completer);
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );

      expect(find.byType(CircularProgressIndicator), findsOneWidget);

      completer.complete(null);
      await tester.pumpAndSettle();

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(find.text('Gerar link'), findsOneWidget);
    });

    testWidgets('estado desativado: gera novo link sem aviso de /fut', (tester) async {
      final fakeRepo = _FakeShareLinkRepository(
        token: null,
        nextRotatedToken: 'first-token-123',
      );
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Link do site desativado'), findsOneWidget);
      expect(find.text('Gerar link'), findsOneWidget);

      await tester.tap(find.byKey(const Key('share_link_generate_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.rotateCalls, 1);
      expect(fakeRepo.lastGroupId, groupId);
      expect(
        find.text(buildGroupShareUrl('first-token-123')),
        findsOneWidget,
      );
      expect(find.byKey(const Key('share_link_rotated_notice')), findsNothing);
    });

    testWidgets('estado ativo: exibe link e copia para área de transferência', (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      final fakeRepo = _FakeShareLinkRepository(token: 'active-tok-1');
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      final expectedUrl = buildGroupShareUrl('active-tok-1');
      expect(find.text(expectedUrl), findsOneWidget);

      await tester.tap(find.byKey(const Key('share_link_copy_button')));
      await tester.pumpAndSettle();

      expect(copiedText, expectedUrl);
      expect(
        find.text('Link copiado para a área de transferência.'),
        findsOneWidget,
      );
    });

    testWidgets('girar link exige confirmação e exibe aviso sobre /fut e FUT_TOKEN', (tester) async {
      final fakeRepo = _FakeShareLinkRepository(
        token: 'old-tok-1',
        nextRotatedToken: 'new-tok-2',
      );
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      // Cancelar não gira o link
      await tester.tap(find.byKey(const Key('share_link_rotate_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('O link atual deixará de funcionar para todos.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(fakeRepo.rotateCalls, 0);

      // Confirmar gera novo link e mostra o aviso (T4-11)
      await tester.tap(find.byKey(const Key('share_link_rotate_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Gerar novo link'));
      await tester.pumpAndSettle();

      expect(fakeRepo.rotateCalls, 1);
      expect(find.text(buildGroupShareUrl('new-tok-2')), findsOneWidget);
      expect(find.byKey(const Key('share_link_rotated_notice')), findsOneWidget);
      expect(find.textContaining('/fut'), findsOneWidget);
      expect(find.textContaining('FUT_TOKEN'), findsOneWidget);
    });

    testWidgets('desativar link exige confirmação e volta ao estado desativado', (tester) async {
      final fakeRepo = _FakeShareLinkRepository(token: 'active-tok-1');
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      // Cancelar mantém ativo
      await tester.tap(find.byKey(const Key('share_link_revoke_button')));
      await tester.pumpAndSettle();
      expect(
        find.text('O link atual deixará de funcionar para todos.'),
        findsOneWidget,
      );
      await tester.tap(find.text('Cancelar'));
      await tester.pumpAndSettle();
      expect(fakeRepo.revokeCalls, 0);

      // Confirmar desativa
      await tester.tap(find.byKey(const Key('share_link_revoke_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilledButton, 'Desativar link'));
      await tester.pumpAndSettle();

      expect(fakeRepo.revokeCalls, 1);
      expect(find.text('Link do site desativado'), findsOneWidget);
      expect(find.text('Gerar link'), findsOneWidget);
      // Depois de desativar, /fut continua apontando para o token antigo.
      expect(find.byKey(const Key('share_link_rotated_notice')), findsOneWidget);
    });

    testWidgets('erro de rede exibe botão Tentar de novo e recupera ao clicar', (tester) async {
      final fakeRepo = _FakeShareLinkRepository(
        token: 'recovered-tok',
        getTokenError: Exception('sem conexão'),
      );
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Erro ao carregar'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsOneWidget);

      fakeRepo.getTokenError = null;
      await tester.tap(find.byKey(const Key('share_link_retry_button')));
      await tester.pumpAndSettle();

      expect(fakeRepo.getTokenCalls, 2);
      expect(
        find.text(buildGroupShareUrl('recovered-tok')),
        findsOneWidget,
      );
    });

    testWidgets('exibe estado de acesso negado quando ShareLinkAccessDenied', (tester) async {
      final fakeRepo = _FakeShareLinkRepository(
        getTokenError: const ShareLinkAccessDenied(),
      );
      setupTestAppServices(shareLinks: fakeRepo);

      await tester.pumpWidget(
        const MaterialApp(home: ShareLinkScreen(groupId: groupId)),
      );
      await tester.pumpAndSettle();

      expect(find.text('Acesso negado'), findsOneWidget);
      expect(find.text('Tentar de novo'), findsNothing);
      expect(find.text('Gerar link'), findsNothing);
    });
  });

  group('SettingsScreen - visibilidade de "Link do site"', () {
    testWidgets('aparece apenas para admin quando shareLinks != null e !isReadOnly', (tester) async {
      // Personal + admin + shareLinks != null -> visível
      setupTestAppServices(
        features: const AppFeatures.personal(),
        shareLinks: _FakeShareLinkRepository(),
      );
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen(groupId: groupId, isAdmin: true)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      await tester.scrollUntilVisible(find.text('Link do site'), 150);
      expect(find.text('Link do site'), findsOneWidget);

      // Personal + não admin + shareLinks != null -> oculto
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen(groupId: groupId, isAdmin: false)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Link do site', skipOffstage: false), findsNothing);

      // Personal + admin + shareLinks == null -> oculto
      setupTestAppServices(
        features: const AppFeatures.personal(),
        shareLinks: null,
      );
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen(groupId: groupId, isAdmin: true)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Link do site', skipOffstage: false), findsNothing);

      // Web readonly + admin + shareLinks != null -> oculto
      setupTestAppServices(
        features: const AppFeatures.webReadonly(),
        shareLinks: _FakeShareLinkRepository(),
      );
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen(groupId: groupId, isAdmin: true)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Link do site', skipOffstage: false), findsNothing);

      // Public (Peladex) + admin + shareLinks == null -> oculto
      setupTestAppServices(
        features: const AppFeatures.public(),
        shareLinks: null,
      );
      await tester.pumpWidget(
        const MaterialApp(home: SettingsScreen(groupId: groupId, isAdmin: true)),
      );
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 50));
      expect(find.text('Link do site', skipOffstage: false), findsNothing);
    });
  });
}
