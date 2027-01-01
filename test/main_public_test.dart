import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/bootstrap_public.dart';
import 'package:app_do_fut/data/local/app_database.dart';
import 'package:app_do_fut/data/local/local_auth_service.dart';
import 'package:app_do_fut/main_public.dart';
import 'package:app_do_fut/models/group_member_model.dart';
import 'package:app_do_fut/screens/group_dashboard_screen.dart';
import 'package:app_do_fut/screens/manage_badges_screen.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/services/dashboard_store.dart';
import 'package:app_do_fut/services/group_bootstrap.dart';
import 'package:app_do_fut/services/theme_manager.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:app_do_fut/theme/neutral_theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    DashboardStore.instance.reset();
    GroupBootstrap.instance.clearMemorySnapshots();
    db = AppDatabase.forTesting(NativeDatabase.memory());
    await bootstrapPublic(database: db);
  });

  tearDown(() async {
    await PublicAppState.closeDatabase();
  });

  group('bootstrapPublic', () {
    test('monta AppServices com AppFeatures.public() e local-owner', () async {
      final services = AppServices.instance;

      expect(PublicAppState.isInitialized, isTrue);
      expect(identical(PublicAppState.database, db), isTrue);

      expect(services.features.hasAuth, isFalse);
      expect(services.features.hasMembershipManagement, isFalse);
      expect(services.features.hasCosmetics, isFalse);
      expect(services.features.hasGoalSounds, isTrue);
      expect(services.features.hasAuditLog, isFalse);
      expect(services.features.hasCloudDraftSync, isFalse);
      expect(services.features.hasAdminDebug, isFalse);
      expect(services.features.hasDbExportImport, isTrue);
      expect(services.features.isReadOnly, isFalse);
      expect(services.features.useLocalizedCardLabels, isTrue);

      expect(services.auth.currentUserId, LocalAuthService.localOwnerId);
      expect(services.auth.currentUserId, 'local-owner');
      expect(services.auth.isSignedIn, isTrue);
      expect(await services.permissions.isAdmin('any-group'), isTrue);
      expect(services.diagnostics, isNull);

      expect(await services.playerAccounts.getMyPlayers(), isEmpty);
      expect(await services.playerAccounts.claimGhostProfiles(), isEmpty);

      // createGroup deve usar o currentUserIdProvider ('local-owner')
      final created = await services.groups.createGroup(
        name: 'Pelada do Bairro',
        adminPlayerName: 'João',
      );
      expect(created.creatorId, 'local-owner');

      final myMembership = await services.members.getMyMembership(created.id);
      expect(myMembership, isNotNull);
      expect(myMembership!.role, GroupMemberModel.roleAdmin);
      expect(myMembership.isAdmin, isTrue);

      final members = await services.members.getMembers(created.id);
      expect(members, hasLength(1));
      expect(members.first.player?.name, 'João');

      expect(
        () => services.members.promoteToAdmin(
          groupId: created.id,
          playerId: members.first.playerId,
        ),
        throwsUnsupportedError,
      );
      expect(
        () => services.members.findGroupByCode('ABC123'),
        throwsUnsupportedError,
      );
    });
  });

  group('PeladaRaizApp (main_public)', () {
    testWidgets(
      'primeiro uso exibe formulário de grupo/dono, valida, cria grupo e abre dashboard',
      (tester) async {
        ThemeManager.instance.resetForTest(
          defaultSelection: AppThemeSelection.publicDefault,
        );
        await tester.pumpWidget(const PeladaRaizApp());
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 50)));
        await tester.pump();
        await tester.pump();

        // Verifica título, tema do Peladex (Súmula + Verde + Escuro) e formulário de boas-vindas
        final expectedTokens =
            AppThemeTokens.fromSelection(AppThemeSelection.publicDefault);
        final materialApp = tester.widget<MaterialApp>(find.byType(MaterialApp));
        expect(materialApp.title, NeutralTheme.appName);
        expect(materialApp.theme?.scaffoldBackgroundColor, expectedTokens.bg);
        expect(materialApp.theme?.colorScheme.primary, expectedTokens.accent);

        expect(find.byType(PublicWelcomeScreen), findsOneWidget);
        expect(find.byType(GroupDashboardScreen), findsNothing);

        // Validação de campos vazios
        await tester.ensureVisible(find.byKey(const Key('public_welcome_submit')));
        await tester.tap(find.byKey(const Key('public_welcome_submit')));
        await tester.pump();
        expect(find.text('Informe o nome do grupo'), findsOneWidget);
        expect(find.text('Informe o nome do dono'), findsOneWidget);

        // Preenche grupo e dono e submete
        await tester.enterText(
          find.byKey(const Key('public_welcome_group_name')),
          'Pelada de Quinta',
        );
        await tester.enterText(
          find.byKey(const Key('public_welcome_owner_name')),
          'Carlos',
        );
        await tester.ensureVisible(find.byKey(const Key('public_welcome_submit')));
        await tester.tap(find.byKey(const Key('public_welcome_submit')));
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        // Grupo foi salvo no SQLite e navegou para o dashboard
        final savedGroups = await tester.runAsync(
          () => AppServices.instance.groups.getMyGroups(),
        );
        expect(savedGroups, hasLength(1));
        expect(savedGroups!.first.name, 'Pelada de Quinta');
        expect(savedGroups.first.creatorId, 'local-owner');

        expect(find.byType(PublicWelcomeScreen), findsNothing);
        expect(find.byType(GroupDashboardScreen), findsOneWidget);
        final dashboard = tester.widget<GroupDashboardScreen>(
          find.byType(GroupDashboardScreen),
        );
        expect(dashboard.groupId, savedGroups.first.id);
        expect(dashboard.groupName, 'Pelada de Quinta');
      },
    );

    testWidgets(
      'segundo uso (grupo já existe) abre direto o dashboard sem pedir cadastro',
      (tester) async {
        await tester.runAsync(
          () => AppServices.instance.groups.createGroup(
            name: 'Pelada Raiz FC',
            adminPlayerName: 'Marcos',
          ),
        );

        await tester.pumpWidget(const PeladaRaizApp());
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 200)));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 100));

        expect(find.byType(PublicWelcomeScreen), findsNothing);
        expect(find.byType(GroupDashboardScreen), findsOneWidget);
        final dashboard = tester.widget<GroupDashboardScreen>(
          find.byType(GroupDashboardScreen),
        );
        expect(dashboard.groupName, 'Pelada Raiz FC');
      },
    );
  });

  group('Ajustes de UI no app público', () {
    testWidgets(
      'SettingsScreen mostra Troféus e Sons de Gol sem expor efeitos visuais no modo público',
      (tester) async {
        final group = await tester.runAsync(
          () => AppServices.instance.groups.createGroup(
            name: 'Pelada Local',
            adminPlayerName: 'Dono',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: NeutralTheme.dark,
            home: SettingsScreen(groupId: group!.id, isAdmin: true),
          ),
        );
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
        await tester.pump();

        await tester.scrollUntilVisible(
          find.text('Troféus e Sons de Gol'),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.text('Troféus e Sons de Gol'), findsOneWidget);
        expect(
          find.text('Configure troféus e áudios de gol locais do grupo.'),
          findsOneWidget,
        );
        expect(find.text('Gerenciamento de Customizáveis'), findsNothing);
        expect(find.textContaining('efeitos visuais'), findsNothing);
      },
    );

    testWidgets(
      'ManageBadgesScreen esconde aba Efeitos e mantém Troféus e Áudios no modo público',
      (tester) async {
        final group = await tester.runAsync(
          () => AppServices.instance.groups.createGroup(
            name: 'Pelada Local',
            adminPlayerName: 'Dono',
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: NeutralTheme.dark,
            home: ManageBadgesScreen(groupId: group!.id),
          ),
        );
        await tester.runAsync(() => Future.delayed(const Duration(milliseconds: 100)));
        await tester.pump();
        await tester.pump();

        expect(find.text('Troféus e Sons de Gol'), findsOneWidget);
        expect(find.text('Troféus'), findsOneWidget);
        expect(find.text('Áudios'), findsOneWidget);
        expect(find.text('Efeitos'), findsNothing);
        expect(find.text('Nenhum troféu criado.'), findsOneWidget);
        expect(find.text('Criar Primeiro Troféu'), findsOneWidget);
      },
    );
  });
}
