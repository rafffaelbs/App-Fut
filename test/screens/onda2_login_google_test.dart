import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/services/auth_service.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/screens/complete_profile_screen.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/login_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/services/google_link_prompt_store.dart';
import 'package:app_do_fut/services/pending_join_store.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/widgets/shared/connect_google_banner.dart';
import 'package:app_do_fut/widgets/shared/vote_entry_card.dart';

import '../helpers/test_app_services.dart';

class _TrackingAuthService extends StubAuthService {
  _TrackingAuthService({
    super.userId = 'u-1',
    super.userEmail = 'lucas@exemplo.com',
    super.googleLinked = false,
  });

  int googleSignInCalls = 0;
  int linkGoogleCalls = 0;
  int signOutCalls = 0;
  AppAuthException? linkError;
  bool linkSucceedsAndMarksLinked = false;
  final StreamController<bool> signedInController =
      StreamController<bool>.broadcast();
  final StreamController<void> authUpdatesController =
      StreamController<void>.broadcast();

  @override
  Stream<bool> get signedInChanges => signedInController.stream;

  @override
  Stream<void> get authStateUpdates => authUpdatesController.stream;

  void emitAuthUpdate({bool? linked}) {
    if (linked != null) googleLinked = linked;
    authUpdatesController.add(null);
  }

  void emitAuthError(Object error) {
    authUpdatesController.addError(error);
  }

  @override
  Future<void> signInWithGoogle({String? redirectTo}) async {
    googleSignInCalls++;
  }

  @override
  Future<void> linkGoogleIdentity({String? redirectTo}) async {
    linkGoogleCalls++;
    if (linkError != null) throw linkError!;
    if (linkSucceedsAndMarksLinked) {
      googleLinked = true;
    }
  }

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
}

class _FakeJoinMembershipRepo extends StubMembershipRepository {
  final GroupModel? foundGroup;
  bool requested = false;

  _FakeJoinMembershipRepo({this.foundGroup});

  @override
  Future<GroupModel?> findGroupByCode(String inviteCode) async => foundGroup;

  @override
  Future<void> requestToJoin({
    required String inviteCode,
    required String desiredName,
  }) async {
    requested = true;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({
      WelcomeStore.prefsKey: true,
    });
  });

  Widget wrap(Widget home) => MaterialApp(
        theme: AppTheme.darkTheme,
        home: home,
      );

  group('Onda 2 — Login, Google, Migração e Telas Novas', () {
    testWidgets(
      'LoginScreen: abas Entrar/Criar conta, botão Google funciona e sem esqueci a senha',
      (tester) async {
        final auth = _TrackingAuthService(userId: null, userEmail: null);
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth,
        );

        await tester.pumpWidget(wrap(const LoginScreen()));
        await tester.pumpAndSettle();

        expect(find.text('Acesse sua conta'), findsOneWidget);
        expect(find.text('Entrar com Google'), findsOneWidget);
        expect(find.textContaining('Esqueci'), findsNothing);

        // Toca no botão Google
        await tester.tap(find.byKey(const Key('login_google_button')));
        await tester.pumpAndSettle();
        expect(auth.googleSignInCalls, 1);

        // Troca para aba Criar conta
        await tester.tap(find.text('Criar conta'));
        await tester.pumpAndSettle();
        expect(find.text('Crie sua conta'), findsOneWidget);
        expect(find.text('Criar conta com Google'), findsOneWidget);
        expect(
          find.byKey(const Key('login_confirm_password_field')),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'CompleteProfileScreen exibe aviso de conta já existente com Google',
      (tester) async {
        setupTestAppServices(features: const AppFeatures.personal());

        await tester.pumpWidget(
          wrap(
            CompleteProfileScreen(
              initialEmail: 'novo@exemplo.com',
              onDone: (_) {},
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('Já tinha conta? Saia, entre com email e conecte o Google.'),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'HomePage sem grupo permite criar grupo, mostra Aguardando aprovação após pedido e Sair limpa PendingJoinStore',
      (tester) async {
        final auth = _TrackingAuthService();
        final members = _FakeJoinMembershipRepo(
          foundGroup: GroupModel(id: 'grp-new', name: 'Pelada de Quinta'),
        );
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth,
          groups: StubGroupsRepository(groups: const []),
          members: members,
        );

        await tester.pumpWidget(
          wrap(const HomePage(autoOpenGroup: false, suggestedName: 'Lucas')),
        );
        await tester.pumpAndSettle();

        // Com FAB e opção de criar grupo + entrar com código
        expect(find.byType(FloatingActionButton), findsOneWidget);
        expect(find.byKey(const Key('empty_create_group_button')), findsOneWidget);
        expect(find.text('Criar meu grupo'), findsOneWidget);
        expect(find.text('Entrar com código de convite'), findsOneWidget);

        // Abre tela de código e solicita entrada
        await tester.tap(find.text('Entrar com código de convite'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'FUT2027');
        await tester.tap(find.text('Solicitar entrada'));
        await tester.pumpAndSettle();

        expect(members.requested, isTrue);
        // Estado fixo "Aguardando aprovação" com Atualizar e Sair (e sem FAB por cima)
        expect(find.byType(FloatingActionButton), findsNothing);
        expect(find.text('Aguardando aprovação'), findsOneWidget);
        expect(find.textContaining('Pelada de Quinta'), findsAtLeastNWidgets(1));
        expect(find.text('Atualizar'), findsOneWidget);
        expect(find.text('Sair'), findsOneWidget);

        final savedPending = await PendingJoinStore.read('u-1');
        expect(savedPending, 'Pelada de Quinta');

        // Tocar em Sair limpa o PendingJoinStore para não ficar preso
        await tester.tap(find.byKey(const Key('pending_approval_signout_button')));
        await tester.pumpAndSettle();

        expect(auth.signOutCalls, 1);
        expect(await PendingJoinStore.read('u-1'), isNull);
      },
    );

    testWidgets(
      'ConnectGoogleBanner: aparece sem Google, trata erro de conta já usada, Mais tarde e some após conectar',
      (tester) async {
        final auth = _TrackingAuthService(googleLinked: false)
          ..linkError = const AppAuthException(
            'Essa conta Google já está em outro cadastro. Fale com o organizador.',
          );
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth,
        );

        await tester.pumpWidget(
          wrap(const Scaffold(body: ConnectGoogleBanner())),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('connect_google_banner')), findsOneWidget);

        // Tenta conectar e recebe erro de conta já usada
        await tester.tap(find.byKey(const Key('connect_google_banner_connect')));
        await tester.pumpAndSettle();
        expect(auth.linkGoogleCalls, 1);
        expect(
          find.text(
            'Essa conta Google já está em outro cadastro. Fale com o organizador.',
          ),
          findsOneWidget,
        );

        // Conectar com sucesso faz o aviso sumir
        auth.linkError = null;
        auth.linkSucceedsAndMarksLinked = true;
        await tester.tap(find.byKey(const Key('connect_google_banner_connect')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('connect_google_banner')), findsNothing);
      },
    );

    test('GoogleLinkPromptStore: Mais tarde dura 7 dias e Não exibir mais é permanente', () async {
      final now = DateTime(2027, 1, 1, 12, 0);
      expect(await GoogleLinkPromptStore.shouldShow('u-2', now: now), isTrue);

      await GoogleLinkPromptStore.snooze('u-2', now: now);
      expect(
        await GoogleLinkPromptStore.shouldShow(
          'u-2',
          now: now.add(const Duration(days: 6)),
        ),
        isFalse,
      );
      expect(
        await GoogleLinkPromptStore.shouldShow(
          'u-2',
          now: now.add(const Duration(days: 7, minutes: 1)),
        ),
        isTrue,
      );

      await GoogleLinkPromptStore.dismissForever('u-2');
      expect(
        await GoogleLinkPromptStore.shouldShow(
          'u-2',
          now: now.add(const Duration(days: 365)),
        ),
        isFalse,
      );
    });

    testWidgets(
      'SettingsScreen: mostra item Conectar com o Google no personal e oculta no Peladex',
      (tester) async {
        final auth = _TrackingAuthService(googleLinked: false);
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth,
          permissions: StubPermissionService(adminResult: true),
        );

        await tester.pumpWidget(
          wrap(const SettingsScreen(groupId: 'grp-1', isAdmin: true)),
        );
        await tester.pumpAndSettle();

        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_connect_google_tile')),
          300,
        );
        expect(find.text('Conectar com o Google'), findsOneWidget);

        // No Peladex (public) não deve aparecer
        setupTestAppServices(
          features: const AppFeatures.public(),
          permissions: StubPermissionService(adminResult: true),
        );
        await tester.pumpWidget(
          wrap(const SettingsScreen(groupId: 'grp-1', isAdmin: true)),
        );
        await tester.pumpAndSettle();
        expect(
          find.byKey(const Key('settings_connect_google_tile')),
          findsNothing,
        );
      },
    );

    testWidgets(
      'ConnectGoogleBanner e SettingsScreen reagem a erro e sucesso vindos pelo stream authStateUpdates',
      (tester) async {
        final auth = _TrackingAuthService(googleLinked: false);
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth,
          permissions: StubPermissionService(adminResult: true),
        );

        // 1) Banner na tela inicial recebe erro pelo stream (retorno OAuth)
        await tester.pumpWidget(
          wrap(const Scaffold(body: ConnectGoogleBanner())),
        );
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('connect_google_banner')), findsOneWidget);

        auth.emitAuthError(
          const AppAuthException(
            'Essa conta Google já está em outro cadastro. Fale com o organizador.',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Essa conta Google já está em outro cadastro. Fale com o organizador.',
          ),
          findsOneWidget,
        );
        expect(find.byKey(const Key('connect_google_banner')), findsOneWidget);

        // Sucesso pelo stream esconde o banner
        auth.emitAuthUpdate(linked: true);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('connect_google_banner')), findsNothing);

        // 2) SettingsScreen recebe erro e depois sucesso pelo stream
        final auth2 = _TrackingAuthService(googleLinked: false);
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth2,
          permissions: StubPermissionService(adminResult: true),
        );
        await tester.pumpWidget(
          wrap(const SettingsScreen(groupId: 'grp-1', isAdmin: true)),
        );
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(
          find.byKey(const Key('settings_connect_google_tile')),
          300,
        );
        expect(find.text('Conectar com o Google'), findsOneWidget);

        auth2.emitAuthError(
          const AppAuthException(
            'Essa conta Google já está em outro cadastro. Fale com o organizador.',
          ),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(
            'Essa conta Google já está em outro cadastro. Fale com o organizador.',
          ),
          findsOneWidget,
        );

        auth2.emitAuthUpdate(linked: true);
        await tester.pumpAndSettle();
        expect(find.text('Conta Google conectada'), findsOneWidget);
      },
    );

    testWidgets(
      'VoteEntryCard ignora erro no stream signedInChanges sem quebrar',
      (tester) async {
        final auth = _TrackingAuthService(googleLinked: false);
        setupTestAppServices(
          features: const AppFeatures.personal(),
          auth: auth,
        );

        await tester.pumpWidget(
          wrap(const Scaffold(body: VoteEntryCard(groupId: 'grp-1'))),
        );
        await tester.pumpAndSettle();

        auth.signedInController.addError(
          const AppAuthException('identity_already_exists'),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'GroupDashboardScreen drawer mostra Criar grupo no app pessoal',
      (tester) async {
        setupTestAppServices(
          features: const AppFeatures.personal(),
          permissions: StubPermissionService(adminResult: true),
        );

        await tester.pumpWidget(
          wrap(
            const GroupDashboardScreen(
              groupId: 'grp-1',
              groupName: 'Pelada de Quinta',
            ),
          ),
        );
        await tester.pumpAndSettle();

        final scaffoldState = tester.firstState<ScaffoldState>(
          find.byType(Scaffold),
        );
        scaffoldState.openDrawer();
        await tester.pumpAndSettle();

        expect(find.text('Entrar com código'), findsOneWidget);
        expect(find.text('Criar grupo'), findsOneWidget);
      },
    );
  });
}
