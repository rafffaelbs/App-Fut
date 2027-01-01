import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/domain/repositories/groups_repository.dart';
import 'package:app_do_fut/domain/services/auth_service.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/main_personal.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/services/last_group_store.dart';
import 'package:app_do_fut/services/welcome_store.dart';
import '../helpers/test_app_services.dart';

class _FakeAuth implements AuthService {
  int signOutCalls = 0;

  @override
  String? get currentUserId => 'user-ficticio-1';

  @override
  String? get currentUserEmail => 'teste@exemplo.com';

  @override
  bool get isSignedIn => true;

  @override
  Stream<bool> get signedInChanges => const Stream.empty();

  @override
  Future<void> signIn(String email, String password) async {}

  @override
  Future<void> signUp(String email, String password) async {}

  @override
  Future<void> signOut() async {
    signOutCalls++;
  }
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
  Future<void> deleteGroup(String groupId) async {
    items = items.where((g) => g.id != groupId).toList();
  }
}

class _FakeOutbox implements MatchOutbox {
  final ValueNotifier<int> pendingNotifier;
  final ValueNotifier<int> failedNotifier;
  final ValueNotifier<String?> lastErrorNotifier = ValueNotifier<String?>(null);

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
  Future<void> flush() async {}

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
      expect(find.text('Nenhum grupo ainda.'), findsOneWidget);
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
  });
}
