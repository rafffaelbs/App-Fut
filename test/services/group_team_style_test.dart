import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/bootstrap_web.dart';
import 'package:app_do_fut/data/supabase/cache_store.dart';
import 'package:app_do_fut/data/supabase/groups_repository.dart';
import 'package:app_do_fut/data/supabase/readonly/snapshot_source.dart';
import 'package:app_do_fut/data/supabase/readonly/token_groups_repository.dart';
import 'package:app_do_fut/domain/repositories/groups_repository.dart';
import 'package:app_do_fut/domain/services/permission_service.dart';
import 'package:app_do_fut/models/group_model.dart';
import 'package:app_do_fut/models/team_style.dart';
import 'package:app_do_fut/screens/settings_screen.dart';
import 'package:app_do_fut/services/team_style_manager.dart';
import 'package:app_do_fut/theme/app_theme.dart';
import 'package:app_do_fut/theme/app_theme_tokens.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _RecordingGroupsRepo implements GroupsRepository {
  final List<({String groupId, String left, String right})> styleUpdates = [];
  bool shouldFailStyleUpdate = false;
  List<GroupModel> groups = [];

  @override
  bool get lastLoadFromCache => false;

  @override
  Future<List<GroupModel>> getMyGroups() async => groups;

  @override
  Future<GroupModel> createGroup({
    required String name,
    String? adminPlayerName,
  }) =>
      throw UnimplementedError();

  @override
  Future<GroupModel> updateGroup(GroupModel group) async => group;

  @override
  Future<GroupModel> updateGroupTeamStyles(
    String groupId, {
    required String left,
    required String right,
  }) async {
    styleUpdates.add((groupId: groupId, left: left, right: right));
    if (shouldFailStyleUpdate) {
      throw Exception('Sem internet');
    }
    return GroupModel(
      id: groupId,
      name: 'Fut Teste',
      teamStyleLeft: left,
      teamStyleRight: right,
    );
  }

  @override
  Future<void> deleteGroup(String groupId) async {}
}

class _SpyPermissionService implements PermissionService {
  int requireAdminCalls = 0;
  bool allow = true;

  @override
  Future<bool> isAdmin(String groupId) async => allow;

  @override
  Future<void> requireAdmin(String groupId, [String? message]) async {
    requireAdminCalls++;
    if (!allow) {
      throw Exception(
          message ?? 'Access denied: Only administrators can edit the group.');
    }
  }
}

Widget _wrapSettings({
  required bool isAdmin,
  String groupId = 'g-1',
}) {
  final theme = AppTheme.build(
    const AppThemeSelection(
      style: AppStyle.sumula,
      color: AppThemeColor.azul,
      mode: ThemeMode.dark,
    ),
  );
  return MaterialApp(
    theme: theme,
    home: SettingsScreen(
      groupId: groupId,
      isAdmin: isAdmin,
    ),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TeamStyleManager.instance.resetForTest();
  });

  group('GroupModel team styles', () {
    test('fromMap/toMap/copyWith preservam team_style_left e team_style_right',
        () {
      final g = GroupModel.fromMap({
        'id': 'g1',
        'name': 'Fut do INF',
        'team_style_left': 'vest:blue',
        'team_style_right': 'bare:white',
      });
      expect(g.teamStyleLeft, 'vest:blue');
      expect(g.teamStyleRight, 'bare:white');

      final map = g.toMap();
      expect(map['team_style_left'], 'vest:blue');
      expect(map['team_style_right'], 'bare:white');

      final copy = g.copyWith(teamStyleLeft: 'any:red');
      expect(copy.teamStyleLeft, 'any:red');
      expect(copy.teamStyleRight, 'bare:white');
    });

    test('colunas vazias/null continuam null', () {
      final g = GroupModel.fromMap({'id': 'g2', 'name': 'Sem Uniforme'});
      expect(g.teamStyleLeft, isNull);
      expect(g.teamStyleRight, isNull);
      expect(g.toMap().containsKey('team_style_left'), isFalse);
      expect(g.toMap().containsKey('team_style_right'), isFalse);
    });
  });

  group('TeamStyleManager.applyFromGroup', () {
    test('aplica e salva no SharedPreferences quando persist=true', () async {
      await TeamStyleManager.instance.applyFromGroup(
        left: 'vest:green',
        right: 'any:white',
      );

      expect(
        TeamStyleManager.instance.left,
        const TeamStyle(TeamKit.vest, TeamColor.green),
      );
      expect(
        TeamStyleManager.instance.right,
        const TeamStyle(TeamKit.any, TeamColor.white),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TeamStyleManager.leftKey), 'vest:green');
      expect(prefs.getString(TeamStyleManager.rightKey), 'any:white');
    });

    test('com colunas vazias mantém o valor atual do aparelho', () async {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(TeamStyleManager.leftKey, 'vest:yellow');
      await prefs.setString(TeamStyleManager.rightKey, 'bare:white');
      TeamStyleManager.instance.resetForTest();
      await TeamStyleManager.instance.load();

      await TeamStyleManager.instance.applyFromGroup(left: null, right: '   ');

      expect(
        TeamStyleManager.instance.left,
        const TeamStyle(TeamKit.vest, TeamColor.yellow),
      );
      expect(
        TeamStyleManager.instance.right,
        const TeamStyle(TeamKit.bare, TeamColor.white),
      );
    });

    test('não sobrescreve SharedPreferences quando persist=false', () async {
      await TeamStyleManager.instance.applyFromGroup(
        left: 'vest:orange',
        right: 'plain:white',
        persist: false,
      );

      expect(
        TeamStyleManager.instance.left,
        const TeamStyle(TeamKit.vest, TeamColor.orange),
      );
      expect(
        TeamStyleManager.instance.right,
        const TeamStyle(TeamKit.plain, TeamColor.white),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TeamStyleManager.leftKey), isNull);
      expect(prefs.getString(TeamStyleManager.rightKey), isNull);
    });
  });

  group('SupabaseGroupsRepository.updateGroupTeamStyles', () {
    test('exige admin, invalida cache e mantém uniformes no cache offline',
        () async {
      final cache = CacheStore();
      final perms = _SpyPermissionService();
      bool networkDown = false;
      String? lastLeft;
      String? lastRight;

      final repo = SupabaseGroupsRepository(
        cache: cache,
        permissions: perms,
        currentUserIdProvider: () => 'u-1',
        remoteFetcher: (_) async {
          if (networkDown) throw Exception('offline');
          return [
            const GroupModel(
              id: 'g-1',
              name: 'Fut do INF',
              teamStyleLeft: 'vest:blue',
              teamStyleRight: 'bare:white',
            ),
          ];
        },
        updateTeamStylesRemote: (
          groupId, {
          required String left,
          required String right,
        }) async {
          lastLeft = left;
          lastRight = right;
          return GroupModel(
            id: groupId,
            name: 'Fut do INF',
            teamStyleLeft: left,
            teamStyleRight: right,
          );
        },
      );

      final online = await repo.getMyGroups();
      expect(online.first.teamStyleLeft, 'vest:blue');
      expect(online.first.teamStyleRight, 'bare:white');

      networkDown = true;
      final fromCache = await repo.getMyGroups();
      expect(repo.lastLoadFromCache, isTrue);
      expect(fromCache.first.teamStyleLeft, 'vest:blue');
      expect(fromCache.first.teamStyleRight, 'bare:white');

      final updated = await repo.updateGroupTeamStyles(
        'g-1',
        left: 'any:red',
        right: 'vest:yellow',
      );
      expect(perms.requireAdminCalls, 1);
      expect(lastLeft, 'any:red');
      expect(lastRight, 'vest:yellow');
      expect(updated.teamStyleLeft, 'any:red');
      expect(await cache.read('groups:my:u-1'), isNull);

      perms.allow = false;
      await expectLater(
        () => repo.updateGroupTeamStyles(
          'g-1',
          left: 'shirt:red',
          right: 'shirt:white',
        ),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('web_readonly snapshot team styles', () {
    test('bootstrapWeb aplica uniformes quando vêm no snapshot', () async {
      final source = SnapshotSource(
        token: 'tok-1',
        initialData: {
          'group': {
            'id': 'grp-1',
            'name': 'Fut Web',
            'team_style_left': 'vest:orange',
            'team_style_right': 'any:white',
          },
          'seasons': [],
          'sessions': [],
          'players': [],
          'members': [],
          'matches': [],
          'lineups': [],
          'events': [],
        },
      );

      final result = await bootstrapWeb(
        tokenOverride: 'tok-1',
        snapshotSourceOverride: source,
        initializeFlutterBinding: false,
      );
      expect(result.isSuccess, isTrue);
      expect(
        TeamStyleManager.instance.left,
        const TeamStyle(TeamKit.vest, TeamColor.orange),
      );
      expect(
        TeamStyleManager.instance.right,
        const TeamStyle(TeamKit.any, TeamColor.white),
      );

      final tokenRepo = TokenGroupsRepository(source);
      expect(
        () => tokenRepo.updateGroupTeamStyles(
          'grp-1',
          left: 'shirt:red',
          right: 'shirt:white',
        ),
        throwsA(isA<UnsupportedError>()),
      );
    });

    test('bootstrapWeb mantém padrão quando snapshot não traz uniformes',
        () async {
      final source = SnapshotSource(
        token: 'tok-2',
        initialData: {
          'group': {
            'id': 'grp-2',
            'name': 'Fut Sem Uniforme',
          },
          'seasons': [],
          'sessions': [],
          'players': [],
          'members': [],
          'matches': [],
          'lineups': [],
          'events': [],
        },
      );

      final result = await bootstrapWeb(
        tokenOverride: 'tok-2',
        snapshotSourceOverride: source,
        initializeFlutterBinding: false,
      );
      expect(result.isSuccess, isTrue);
      expect(TeamStyleManager.instance.left, TeamStyle.defaultLeft);
      expect(TeamStyleManager.instance.right, TeamStyle.defaultRight);
    });
  });

  group('SettingsScreen — Uniformes dos Times', () {
    testWidgets(
        'app pessoal (admin): grava no grupo ao escolher, inverter e restaurar',
        (tester) async {
      final repo = _RecordingGroupsRepo();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        groups: repo,
      );

      await tester.pumpWidget(_wrapSettings(isAdmin: true));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('kit_Lado esquerdo_vest')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Fica salvo para todo o grupo'),
        findsOneWidget,
      );
      expect(
        find.textContaining('deste aparelho'),
        findsNothing,
      );

      // Troca o lado esquerdo para Colete
      await tester.tap(find.byKey(const ValueKey('kit_Lado esquerdo_vest')));
      await tester.pumpAndSettle();

      expect(repo.styleUpdates.length, 1);
      expect(repo.styleUpdates.last.groupId, 'g-1');
      expect(repo.styleUpdates.last.left, 'vest:red');
      expect(repo.styleUpdates.last.right, 'shirt:white');

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TeamStyleManager.leftKey), 'vest:red');

      // Inverter lados
      await tester.ensureVisible(find.text('Inverter lados'));
      await tester.tap(find.text('Inverter lados'));
      await tester.pumpAndSettle();

      expect(repo.styleUpdates.length, 2);
      expect(repo.styleUpdates.last.left, 'shirt:white');
      expect(repo.styleUpdates.last.right, 'vest:red');
      expect(prefs.getString(TeamStyleManager.leftKey), 'shirt:white');
      expect(prefs.getString(TeamStyleManager.rightKey), 'vest:red');

      // Restaurar padrão
      await tester.ensureVisible(find.text('Restaurar padrão'));
      await tester.tap(find.text('Restaurar padrão'));
      await tester.pumpAndSettle();

      expect(repo.styleUpdates.length, 3);
      expect(repo.styleUpdates.last.left, 'shirt:red');
      expect(repo.styleUpdates.last.right, 'shirt:white');
    });

    testWidgets(
        'app pessoal (admin) sem internet: salva no aparelho e avisa claramente',
        (tester) async {
      final repo = _RecordingGroupsRepo()..shouldFailStyleUpdate = true;
      setupTestAppServices(
        features: const AppFeatures.personal(),
        groups: repo,
      );

      await tester.pumpWidget(_wrapSettings(isAdmin: true));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('kit_Lado esquerdo_bare')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('kit_Lado esquerdo_bare')));
      await tester.pumpAndSettle();

      expect(repo.styleUpdates.length, 1);
      expect(
        TeamStyleManager.instance.left,
        const TeamStyle(TeamKit.bare, TeamColor.red),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TeamStyleManager.leftKey), 'bare:red');
      expect(
        find.text(
            'Uniforme salvo neste aparelho, mas ainda não foi enviado para o grupo.'),
        findsAtLeastNWidgets(1),
      );
    });

    testWidgets('app público (Peladex): mantém texto local e não grava no grupo',
        (tester) async {
      final repo = _RecordingGroupsRepo();
      setupTestAppServices(
        features: const AppFeatures.public(),
        groups: repo,
      );

      await tester.pumpWidget(_wrapSettings(isAdmin: true));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('kit_Lado esquerdo_vest')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('deste aparelho'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('kit_Lado esquerdo_vest')));
      await tester.pumpAndSettle();

      expect(repo.styleUpdates, isEmpty);
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString(TeamStyleManager.leftKey), 'vest:red');
    });

    testWidgets('app pessoal (membro comum): não tenta gravar no grupo',
        (tester) async {
      final repo = _RecordingGroupsRepo();
      setupTestAppServices(
        features: const AppFeatures.personal(),
        groups: repo,
      );

      await tester.pumpWidget(_wrapSettings(isAdmin: false));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('kit_Lado esquerdo_vest')),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.pumpAndSettle();

      expect(
        find.textContaining('Apenas administradores alteram o uniforme'),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('kit_Lado esquerdo_vest')));
      await tester.pumpAndSettle();

      expect(repo.styleUpdates, isEmpty);
    });
  });
}
