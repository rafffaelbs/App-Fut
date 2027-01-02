import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/groups_repository.dart';
import 'package:app_do_fut/domain/repositories/player_account_repository.dart';
import 'package:app_do_fut/domain/services/auth_service.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/login_screen.dart';
import 'package:app_do_fut/screens/welcome_theme_screen.dart';
import 'package:app_do_fut/services/admin_action_gate.dart';
import 'package:app_do_fut/services/last_group_store.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import '../helpers/test_app_services.dart';

class _FakeAuth implements AuthService {
  int signOutCalls = 0;
  bool _signedIn = true;
  String? _userId = 'user-ficticio-1';
  String? _userEmail = 'teste@exemplo.com';
  final StreamController<bool> _controller = StreamController<bool>.broadcast();

  @override
  String? get currentUserId => _userId;

  @override
  String? get currentUserEmail => _userEmail;

  @override
  bool get isSignedIn => _signedIn;

  @override
  bool get hasGoogleIdentity => false;

  @override
  Stream<bool> get signedInChanges => _controller.stream;

  @override
  Stream<void> get authStateUpdates => const Stream<void>.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signUp(String email, String password) async {}

  @override
  Future<void> signInWithGoogle({String? redirectTo}) async {}

  @override
  Future<void> linkGoogleIdentity({String? redirectTo}) async {}

  @override
  Future<void> refreshSession() async {}

  @override
  Future<void> signOut() async {
    signOutCalls++;
    _signedIn = false;
    _userId = null;
    _userEmail = null;
    _controller.add(false);
  }
}

class _FakePlayerAccounts implements PlayerAccountRepository {
  @override
  Future<List<PlayerModel>> claimGhostProfiles() async => [];

  @override
  Future<List<PlayerModel>> getMyPlayers() async =>
      [PlayerModel(id: 'p-1', name: 'Jogador Teste')];
}

class _AlwaysPassAuthenticator implements DeviceAuthenticator {
  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<bool> authenticate({required String localizedReason}) async => true;
}

class _FakeGroupsRepo implements GroupsRepository {
  List<GroupModel> items;
  bool fromCache;

  _FakeGroupsRepo({this.items = const [], this.fromCache = false});

  @override
  bool get lastLoadFromCache => fromCache;

  @override
  Future<List<GroupModel>> getMyGroups() async => items;

  @override
  Future<GroupModel> createGroup({
    required String name,
    String? adminPlayerName,
  }) async {
    final created = GroupModel(id: 'g-novo', name: name);
    items = [...items, created];
    return created;
  }

  @override
  Future<GroupModel> updateGroup(GroupModel group) async => group;

  @override
  Future<GroupModel> updateGroupTeamStyles(
    String groupId, {
    required String left,
    required String right,
  }) async {
    return GroupModel(
      id: groupId,
      name: '',
      teamStyleLeft: left,
      teamStyleRight: right,
    );
  }

  @override
  Future<void> deleteGroup(String groupId) async {
    items = items.where((g) => g.id != groupId).toList();
  }
}

class _FakeOutbox implements MatchOutbox {
  final ValueNotifier<int> pendingNotifier;
  final ValueNotifier<int> failedNotifier;
  final ValueNotifier<String?> lastErrorNotifier = ValueNotifier<String?>(null);
  int flushCalls = 0;

  _FakeOutbox({int pending = 0, int failed = 0})
      : pendingNotifier = ValueNotifier<int>(pending),
        failedNotifier = ValueNotifier<int>(failed);

  @override
  ValueListenable<int> get pending => pendingNotifier;

  @override
  ValueListenable<int> get failed => failedNotifier;

  @override
  ValueListenable<String?> get lastError => lastErrorNotifier;

  @override
  Future<void> enqueue(Map<String, dynamic> job) async {}

  @override
  Future<void> flush() async {
    flushCalls++;
  }

  @override
  Future<void> refreshCounts() async {}

  @override
  Future<List<Map<String, dynamic>>> failedJobs() async => [];

  @override
  Future<void> retryFailed(String matchId) async {}

  @override
  Future<void> discardFailed(String matchId) async {}

  @override
  Future<void> removeByMatchId(String matchId) async {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupA = GroupModel(id: 'g-a', name: 'Grupo Alfa');
  const groupB = GroupModel(id: 'g-b', name: 'Grupo Beta');

  setUp(() {
    SharedPreferences.setMockInitialValues({
      WelcomeStore.prefsKey: true,
    });
  });

  group('Item 16 — App pessoal abre direto no grupo', () {
    testWidgets('com um só grupo, abre direto o GroupDashboardScreen e salva último grupo',
        (tester) async {
      final auth = _FakeAuth();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        groups: _FakeGroupsRepo(items: [groupA]),
        permissions: StubPermissionService(adminResult: true),
        outbox: _FakeOutbox(),
      );

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();

      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      final dashboard = tester.widget<GroupDashboardScreen>(
        find.byType(GroupDashboardScreen),
      );
      expect(dashboard.groupId, 'g-a');
      expect(await LastGroupStore.read(auth.currentUserId), 'g-a');
    });

    testWidgets('com vários grupos, abre direto o último grupo salvo',
        (tester) async {
      final auth = _FakeAuth();
      SharedPreferences.setMockInitialValues({
        WelcomeStore.prefsKey: true,
        LastGroupStore.keyForUser(auth.currentUserId!): 'g-b',
      });
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        groups: _FakeGroupsRepo(items: [groupA, groupB]),
        permissions: StubPermissionService(adminResult: false),
        outbox: _FakeOutbox(),
      );

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();

      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      final dashboard = tester.widget<GroupDashboardScreen>(
        find.byType(GroupDashboardScreen),
      );
      expect(dashboard.groupId, 'g-b');
      expect(dashboard.groupName, 'Grupo Beta');
    });

    testWidgets('com 0 grupos, mostra tela de entrar/criar sem lixo antigo',
        (tester) async {
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: _FakeAuth(),
        groups: _FakeGroupsRepo(items: const []),
        outbox: _FakeOutbox(),
      );

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();

      expect(find.byType(GroupDashboardScreen), findsNothing);
      expect(find.text('Você ainda não está em nenhum grupo'), findsOneWidget);
      expect(find.text('Entrar com código de convite'), findsOneWidget);
      expect(find.byType(BottomAppBar), findsNothing);
      expect(find.text('Society™ Team 2024'), findsNothing);
      expect(find.text('Sobre'), findsNothing);

      // Abre o drawer da HomePage e verifica que não tem "Sobre" nem rodapé antigo
      final scaffoldState = tester.state<ScaffoldState>(find.byType(Scaffold));
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('Sobre'), findsNothing);
      expect(find.text('Society™ Team 2024'), findsNothing);
      expect(find.text('Entrar com código'), findsOneWidget);
      expect(find.text('Sair'), findsOneWidget);
    });

    testWidgets('menu do grupo (admin): mostra todas as ações e troca de grupo',
        (tester) async {
      final auth = _FakeAuth();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        groups: _FakeGroupsRepo(items: [groupA, groupB]),
        permissions: StubPermissionService(adminResult: true),
        outbox: _FakeOutbox(pending: 2),
      );
      await LastGroupStore.save(auth.currentUserId, 'g-a');

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();

      // Abriu direto no grupo com aviso de outbox
      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      expect(find.byIcon(Icons.cloud_upload_outlined), findsOneWidget);

      // Abre o menu lateral do grupo
      final scaffoldState = tester.state<ScaffoldState>(
        find.descendant(
          of: find.byType(GroupDashboardScreen),
          matching: find.byType(Scaffold),
        ),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('Trocar de grupo'), findsOneWidget);
      expect(find.text('Entrar com código'), findsOneWidget);
      expect(find.text('Criar grupo'), findsOneWidget);
      expect(find.text('Editar grupo'), findsOneWidget);
      expect(find.text('Excluir grupo'), findsOneWidget);

      await tester.tap(find.text('Trocar de grupo'));
      await tester.pumpAndSettle();

      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Grupo Alfa'), findsOneWidget);
      expect(find.text('Grupo Beta'), findsOneWidget);
    });

    testWidgets('menu do grupo (não admin): esconde Editar/Excluir e Sair funciona',
        (tester) async {
      final auth = _FakeAuth();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        groups: _FakeGroupsRepo(items: [groupA], fromCache: true),
        permissions: StubPermissionService(adminResult: false),
        outbox: _FakeOutbox(),
      );

      await tester.pumpWidget(const MaterialApp(home: HomePage()));
      await tester.pumpAndSettle();

      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      // Aviso de cache offline continua visível dentro do grupo
      expect(find.text('Sem conexão. Mostrando dados salvos.'), findsOneWidget);

      final scaffoldState = tester.state<ScaffoldState>(
        find.descendant(
          of: find.byType(GroupDashboardScreen),
          matching: find.byType(Scaffold),
        ),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      expect(find.text('Trocar de grupo'), findsOneWidget);
      expect(find.text('Entrar com código'), findsOneWidget);
      expect(find.text('Criar grupo'), findsOneWidget);
      expect(find.text('Editar grupo'), findsNothing);
      expect(find.text('Excluir grupo'), findsNothing);
      expect(find.text('Sair'), findsOneWidget);

      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();
      expect(auth.signOutCalls, 1);
    });

    testWidgets('AuthGate permanece na árvore ao auto-abrir grupo, resume dispara flush e Sair volta para LoginScreen',
        (tester) async {
      final auth = _FakeAuth();
      final outbox = _FakeOutbox(pending: 2);
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        playerAccounts: _FakePlayerAccounts(),
        groups: _FakeGroupsRepo(items: [groupA]),
        permissions: StubPermissionService(adminResult: true),
        outbox: outbox,
      );

      await tester.pumpWidget(const MaterialApp(home: AuthGate()));
      await tester.pumpAndSettle();

      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      expect(find.byType(AuthGate), findsOneWidget);

      final flushBeforeResume = outbox.flushCalls;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pumpAndSettle();
      expect(outbox.flushCalls, greaterThan(flushBeforeResume));

      final scaffoldState = tester.state<ScaffoldState>(
        find.descendant(
          of: find.byType(GroupDashboardScreen),
          matching: find.byType(Scaffold),
        ),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();

      final drawerList = find.descendant(
        of: find.byType(Drawer),
        matching: find.byType(ListView),
      );
      await tester.dragUntilVisible(
        find.text('Sair'),
        drawerList,
        const Offset(0, -150),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Sair'));
      await tester.pumpAndSettle();

      expect(auth.signOutCalls, 1);
      expect(find.byType(LoginScreen), findsOneWidget);
      expect(find.byType(GroupDashboardScreen), findsNothing);
    });

    testWidgets('WelcomeThemeScreen aparece ao auto-abrir direto no grupo quando ainda não foi vista',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final auth = _FakeAuth();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        playerAccounts: _FakePlayerAccounts(),
        groups: _FakeGroupsRepo(items: [groupA]),
        permissions: StubPermissionService(adminResult: true),
        outbox: _FakeOutbox(),
      );

      await tester.pumpWidget(const MaterialApp(home: AuthGate()));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeThemeScreen), findsOneWidget);
      expect(find.text('Escolha o visual do app'), findsOneWidget);
      expect(find.byType(AuthGate, skipOffstage: false), findsOneWidget);

      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();

      expect(find.byType(WelcomeThemeScreen), findsNothing);
      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      expect(find.byType(AuthGate), findsOneWidget);
      expect(await WelcomeStore.shouldShowWelcome(), isFalse);
    });

    testWidgets('Trocar de grupo, criar grupo e excluir grupo mantêm AuthGate na árvore',
        (tester) async {
      final previousGate = AdminActionGate.instance;
      AdminActionGate.instance =
          AdminActionGate(authenticator: _AlwaysPassAuthenticator());
      addTearDown(() => AdminActionGate.instance = previousGate);

      final auth = _FakeAuth();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        auth: auth,
        playerAccounts: _FakePlayerAccounts(),
        groups: _FakeGroupsRepo(items: [groupA, groupB]),
        permissions: StubPermissionService(adminResult: true),
        outbox: _FakeOutbox(),
      );
      await LastGroupStore.save(auth.currentUserId, 'g-a');

      await tester.pumpWidget(const MaterialApp(home: AuthGate()));
      await tester.pumpAndSettle();

      expect(find.byType(AuthGate), findsOneWidget);
      expect(find.byType(GroupDashboardScreen), findsOneWidget);

      // 1. Trocar de grupo
      var scaffoldState = tester.state<ScaffoldState>(
        find.descendant(
          of: find.byType(GroupDashboardScreen),
          matching: find.byType(Scaffold),
        ),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Trocar de grupo'));
      await tester.pumpAndSettle();

      expect(find.byType(AuthGate), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Grupo Alfa'), findsOneWidget);

      // Reabre Grupo Alfa para testar criar e excluir pelo menu do grupo
      await tester.tap(find.text('Grupo Alfa'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthGate), findsOneWidget);
      expect(find.byType(GroupDashboardScreen), findsOneWidget);

      // 2. Criar grupo
      scaffoldState = tester.state<ScaffoldState>(
        find.descendant(
          of: find.byType(GroupDashboardScreen),
          matching: find.byType(Scaffold),
        ),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Criar grupo'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'Grupo Novo');
      await tester.tap(find.text('CRIAR GRUPO'));
      await tester.pumpAndSettle();

      expect(find.byType(AuthGate), findsOneWidget);
      expect(find.byType(GroupDashboardScreen), findsOneWidget);
      final createdDashboard = tester.widget<GroupDashboardScreen>(
        find.byType(GroupDashboardScreen),
      );
      expect(createdDashboard.groupName, 'Grupo Novo');

      // 3. Excluir grupo
      scaffoldState = tester.state<ScaffoldState>(
        find.descendant(
          of: find.byType(GroupDashboardScreen),
          matching: find.byType(Scaffold),
        ),
      );
      scaffoldState.openDrawer();
      await tester.pumpAndSettle();
      await tester.tap(find.text('Excluir grupo'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Excluir'));
      await tester.pumpAndSettle();

      expect(find.byType(AuthGate), findsOneWidget);
      expect(find.byType(HomePage), findsOneWidget);
      expect(find.text('Grupo Novo'), findsNothing);
      expect(find.text('Grupo Alfa'), findsOneWidget);
    });
  });
}
