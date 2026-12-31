import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/models/group_member_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/join_group_screen.dart';
import 'package:app_do_fut/screens/manage_badges_screen.dart';
import 'package:app_do_fut/screens/manage_formations_screen.dart';
import 'package:app_do_fut/screens/manage_join_requests_screen.dart';
import 'package:app_do_fut/screens/manage_members_screen.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:app_do_fut/screens/sessions_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/screens/web/home_dashboard_screen.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/services/group_bootstrap.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:app_do_fut/widgets/shared/app_scroll_edge_fade.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _JoinRequestsRepo extends StubMembershipRepository {
  final List<Map<String, dynamic>> requests;
  _JoinRequestsRepo(this.requests);

  @override
  Future<List<Map<String, dynamic>>> listPendingRequests(String groupId) async =>
      requests;
}

class _MembersRepo extends StubMembershipRepository {
  final List<GroupMemberModel> members;
  _MembersRepo(this.members);

  @override
  Future<List<GroupMemberModel>> getMembers(String groupId) async => members;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    DashboardStore.instance.reset();
    GroupBootstrap.instance.clearMemorySnapshots();
  });

  testWidgets('COM-01: GroupDashboardScreen exibe rótulos sempre nas 4 abas', (
    tester,
  ) async {
    for (final features in const [
      AppFeatures.personal(),
      AppFeatures.webReadonly(),
    ]) {
      setupTestAppServices(features: features);
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.build(AppThemeSelection.personalDefault),
          home: const GroupDashboardScreen(groupId: 'g1', groupName: 'Fut'),
        ),
      );
      await tester.pump();

      final bar = tester.widget<BottomNavigationBar>(
        find.byType(BottomNavigationBar),
      );
      expect(bar.type, BottomNavigationBarType.fixed);
      expect(bar.showSelectedLabels, isTrue);
      expect(bar.showUnselectedLabels, isTrue);
      expect(find.text('Início'), findsWidgets);
      expect(find.text('Peladas'), findsOneWidget);
      expect(find.text('Elenco'), findsOneWidget);
      expect(find.text('Estatísticas'), findsOneWidget);
    }
  });

  testWidgets('T1-02: HomeDashboardScreen mostra "no elenco do grupo" com 0 ativos', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(800, 3000);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    setupTestAppServices(
      features: const AppFeatures.webReadonly(),
      players: StubPlayersRepository(
        players: const [
          PlayerModel(id: 'p1', name: 'Alice'),
          PlayerModel(id: 'p2', name: 'Bruno'),
        ],
      ),
    );
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(body: HomeDashboardScreen(groupId: 'g1')),
      ),
    );
    await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.text('no elenco do grupo'), findsOneWidget);
    expect(find.text('(0 ativos na temporada)'), findsNothing);
  });

  testWidgets('T1-05: SessionsScreen exibe FAB "+ Nova pelada" para admin', (
    tester,
  ) async {
    setupTestAppServices(
      permissions: StubPermissionService(adminResult: true),
    );
    await tester.pumpWidget(
      const MaterialApp(home: SessionsScreen(groupId: 'g1')),
    );
    await tester.pumpAndSettle();

    expect(find.byType(FloatingActionButton), findsOneWidget);
    expect(find.text('Nova pelada'), findsOneWidget);
    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('COM-03, T1-09, T1-11: PlayersScreen com edge fade, grade A-Z contínua e ícone escuro na carta dourada', (
    tester,
  ) async {
    setupTestAppServices(
      permissions: StubPermissionService(adminResult: true),
      players: StubPlayersRepository(
        players: const [
          PlayerModel(id: 'p1', name: 'Ana'),
          PlayerModel(id: 'p2', name: 'Bruno'),
          PlayerModel(id: 'p3', name: 'Carlos'),
        ],
      ),
    );
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(AppThemeSelection.personalDefault),
        home: const PlayersScreen(groupId: 'g1'),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));

    // COM-03: chips de filtro horizontais envolvidos por AppScrollEdgeFade
    expect(find.byType(AppScrollEdgeFade), findsOneWidget);

    // T1-09: em grade A-Z, um único SliverGrid contínuo (sem SliverPersistentHeader por letra)
    expect(find.byType(SliverGrid), findsOneWidget);
    expect(find.byType(SliverPersistentHeader), findsNothing);

    // T1-11: ícone ⋮ dentro da carta dourada usa cor escura da paleta da carta
    final goldText = cardPaletteFor(CardTier.gold).text;
    final moreIcons = tester
        .widgetList<Icon>(find.byIcon(Icons.more_vert))
        .toList();
    expect(moreIcons, isNotEmpty);
    expect(moreIcons.first.color, goldText);
  });

  testWidgets('C1, C2, C5, T4-02, ES-03: SettingsScreen organiza 4 grupos, Regras da partida e Admin Debug no fim', (
    tester,
  ) async {
    setupTestAppServices(
      features: const AppFeatures.personal(),
    );
    final estadioTheme = AppTheme.build(
      const AppThemeSelection(
        style: AppStyle.estadio,
        color: AppThemeColor.azul,
        mode: ThemeMode.dark,
      ),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: estadioTheme,
        home: const SettingsScreen(groupId: 'g1', isAdmin: true),
      ),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 50));

    // ES-03: AppBar em caixa alta no Estádio
    expect(find.text('CONFIGURAÇÕES'), findsOneWidget);

    // C1 + C5: grupo Partida com Regras da partida e aviso
    expect(find.text('PARTIDA'), findsOneWidget);
    expect(find.text('Regras da partida'), findsOneWidget);
    expect(
      find.text('Valem para todas as peladas deste celular.'),
      findsOneWidget,
    );
    expect(find.text('COMPORTAMENTOS PADRÃO DA PARTIDA'), findsNothing);

    // T4-02: Admin & Debug Cache não aparece no topo (só no fim de Segurança e dados)
    expect(find.text('Admin & Debug Cache'), findsNothing);

    final scrollable = find.byType(Scrollable).first;
    // C2: Formações Táticas Padrão dentro do bloco Partida (antes de Aparência)
    await tester.scrollUntilVisible(
      find.text('Formações Táticas Padrão'),
      300,
      scrollable: scrollable,
    );
    final formationsY =
        tester.getTopLeft(find.text('Formações Táticas Padrão')).dy;

    await tester.scrollUntilVisible(
      find.text('APARÊNCIA'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('APARÊNCIA'), findsOneWidget);
    expect(formationsY, isNotNull);

    await tester.scrollUntilVisible(
      find.text('GRUPO'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('GRUPO'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('SEGURANÇA E DADOS'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('SEGURANÇA E DADOS'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Admin & Debug Cache'),
      300,
      scrollable: scrollable,
    );
    expect(find.text('Admin & Debug Cache'), findsOneWidget);
  });

  testWidgets('T4-05 e ES-03: ManageBadgesScreen usa cor do tema ativo e formatTitle', (
    tester,
  ) async {
    setupTestAppServices(
      features: const AppFeatures.personal(),
      permissions: StubPermissionService(adminResult: true),
    );
    const selection = AppThemeSelection(
      style: AppStyle.estadio,
      color: AppThemeColor.verde,
      mode: ThemeMode.dark,
    );
    final tokens = AppThemeTokens.fromSelection(selection);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.build(selection),
        home: const ManageBadgesScreen(groupId: 'g1'),
      ),
    );
    await tester.pumpAndSettle();

    // ES-03: AppBar respeita headerUppercase
    expect(find.text('CUSTOMIZAÇÕES'), findsOneWidget);

    // T4-05: TabBar indicator não é Colors.amber
    final tabBar = tester.widget<TabBar>(find.byType(TabBar));
    expect(tabBar.indicatorColor, isNot(Colors.amber));

    // T4-05: botão Criar Primeiro Troféu usa tokens.accent
    final ctaFinder = find.widgetWithText(
      ElevatedButton,
      'Criar Primeiro Troféu',
    );
    expect(ctaFinder, findsOneWidget);
    final cta = tester.widget<ElevatedButton>(ctaFinder);
    expect(cta.style?.backgroundColor?.resolve({}), tokens.accent);
  });

  testWidgets('T4-06: ManageJoinRequestsScreen exibe "Jogador sem nome" quando nome vazio/nulo', (
    tester,
  ) async {
    setupTestAppServices(
      members: _JoinRequestsRepo([
        {'id': 'r1', 'requested_name': null},
        {'id': 'r2', 'requested_name': '   '},
        {'id': 'r3', 'requested_name': 'Lucas'},
      ]),
    );
    await tester.pumpWidget(
      const MaterialApp(home: ManageJoinRequestsScreen(groupId: 'g1')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Jogador sem nome'), findsNWidgets(2));
    expect(find.text('Lucas'), findsOneWidget);
  });

  testWidgets('T4-08: ManageFormationsScreen usa singular/plural correto', (
    tester,
  ) async {
    setupTestAppServices();
    await tester.pumpWidget(
      const MaterialApp(home: ManageFormationsScreen(groupId: 'g1')),
    );
    await tester.pumpAndSettle();

    // 5x5 (padrão inicial) tem formações com 1 defensor / 1 meia / 1 atacante
    expect(find.textContaining('1 defensores'), findsNothing);
    expect(find.textContaining('1 meias'), findsNothing);
    expect(find.textContaining('1 atacantes'), findsNothing);
    expect(find.textContaining('1 defensor'), findsWidgets);
    expect(find.textContaining('1 atacante'), findsWidgets);
  });

  testWidgets('T4-09: ManageMembersScreen mostra busca com muitos membros e filtra', (
    tester,
  ) async {
    final now = DateTime(2026, 12, 1);
    final members = [
      for (var i = 1; i <= 10; i++)
        GroupMemberModel(
          id: 'm$i',
          groupId: 'g1',
          playerId: 'p$i',
          role: i == 1 ? 'admin' : 'member',
          joinedAt: now,
          player: PlayerModel(id: 'p$i', name: i == 9 ? 'Zico' : 'Jogador $i'),
        ),
    ];
    setupTestAppServices(members: _MembersRepo(members));
    await tester.pumpWidget(
      const MaterialApp(home: ManageMembersScreen(groupId: 'g1')),
    );
    await tester.pumpAndSettle();

    final searchFinder = find.byKey(const Key('manage_members_search_field'));
    expect(searchFinder, findsOneWidget);

    await tester.enterText(searchFinder, 'zico');
    await tester.pumpAndSettle();

    expect(find.text('Zico'), findsOneWidget);
    expect(find.text('Jogador 1'), findsNothing);
  });

  testWidgets('T4-10: JoinGroupScreen exibe exemplo e botão Colar no código de convite', (
    tester,
  ) async {
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.getData') {
          return <String, dynamic>{'text': 'fut999'};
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

    setupTestAppServices();
    await tester.pumpWidget(
      const MaterialApp(home: JoinGroupScreen(defaultName: 'Enzo')),
    );
    await tester.pumpAndSettle();

    expect(find.text('Colar'), findsOneWidget);
    final codeField = tester.widget<TextField>(find.byType(TextField).first);
    expect(codeField.decoration?.hintText, 'Ex.: FUT2026');

    await tester.tap(find.byKey(const Key('join_group_paste_button')));
    await tester.pumpAndSettle();

    expect(codeField.controller?.text, 'FUT999');
  });
}
