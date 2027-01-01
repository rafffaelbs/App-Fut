import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:app_do_fut/services/ratings_backup_store.dart';
import 'package:app_do_fut/utils/community_ratings_csv.dart';
import 'package:app_do_fut/utils/overall_calculator.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _NoopOutbox implements MatchOutbox {
  final ValueNotifier<int> _pending = ValueNotifier(0);
  final ValueNotifier<int> _failed = ValueNotifier(0);
  final ValueNotifier<String?> _lastError = ValueNotifier(null);

  @override
  ValueListenable<int> get pending => _pending;
  @override
  ValueListenable<int> get failed => _failed;
  @override
  ValueListenable<String?> get lastError => _lastError;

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

class _FakePlayersRepo extends StubPlayersRepository {
  final List<PlayerModel> store;
  final Map<String, CommunityAttributes> updatedAttrs = {};

  _FakePlayersRepo(this.store);

  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async =>
      [...store];

  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) async =>
      [...store];

  @override
  Future<PlayerModel> setCommunityAttributes({
    required String groupId,
    required String playerId,
    required CommunityAttributes attributes,
  }) async {
    updatedAttrs[playerId] = attributes;
    final idx = store.indexWhere((p) => p.id == playerId);
    final updated = store[idx].copyWith(community: attributes);
    store[idx] = updated;
    return updated;
  }
}

class _PermService extends StubPermissionService {
  final bool admin;
  _PermService(this.admin);

  @override
  Future<bool> isAdmin(String groupId) async => admin;
}

AppServices _buildServices({
  required AppFeatures features,
  required _FakePlayersRepo playersRepo,
  bool isAdmin = true,
}) =>
    AppServices(
      features: features,
      groups: StubGroupsRepository(),
      members: StubMembershipRepository(),
      seasons: StubSeasonsRepository(),
      players: playersRepo,
      playerAccounts: StubPlayerAccountRepository(),
      sessions: StubSessionsRepository(),
      matches: StubMatchesRepository(),
      sessionArrivals: StubSessionArrivalsRepository(),
      actionLogs: StubActionLogsRepository(),
      auth: StubAuthService(),
      permissions: _PermService(isAdmin),
      outbox: _NoopOutbox(),
      matchHistory: StubMatchHistoryStore(),
      customBadges: StubCustomBadgesRepository(),
    );

void _setupViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets(
    'PlayersScreen -> Importar notas (.csv) confere, salva backup, limpa ratingOverride e preserva quem não está no CSV',
    (tester) async {
      _setupViewport(tester);

      final players = [
        const PlayerModel(
          id: 'p1',
          name: 'Ana Clara',
          communityPac: 50,
          communitySho: 50,
          communityPas: 50,
          communityDri: 50,
          communityDef: 50,
          communityPhy: 50,
          communityRatingOverride: 88,
        ),
        const PlayerModel(
          id: 'p2',
          name: 'Beto Silva',
          communityPac: 60,
          communitySho: 61,
          communityPas: 62,
          communityDri: 63,
          communityDef: 64,
          communityPhy: 65,
          communityRatingOverride: 77,
        ),
      ];
      final repo = _FakePlayersRepo(players);
      AppServices.instance = _buildServices(
        features: AppFeatures.personal(),
        playersRepo: repo,
        isAdmin: true,
      );

      const fakeCsv =
          'player_id,jogador,avg_pac,avg_sho,avg_pas,avg_dri,avg_def,avg_phy\n'
          'p1,Ana Clara,82,78,74,80,66,72\n'
          ',Fantasma,50,50,50,50,50,50\n'
          'p2,Beto Silva,150,50,50,50,50,50\n';

      await tester.pumpWidget(
        MaterialApp(
          home: PlayersScreen(
            groupId: 'g1',
            pickCsvFilesForImport: ({required allowMultiple}) async => const [
              NamedCsvFile(name: 'medias.csv', content: fakeCsv),
            ],
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Abre o menu e navega para Importar notas (.csv)
      await tester.tap(find.byKey(const Key('players_more_actions_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Importar notas (.csv)'));
      await tester.pumpAndSettle();

      expect(find.text('Importar notas (.csv)'), findsOneWidget);

      // Escolhe CSV fake
      await tester.tap(find.byKey(const Key('import_csv_pick_button')));
      await tester.pumpAndSettle();

      // Mostra conferência com reconhecido, não encontrado e recusado
      expect(find.text('Reconhecidos (1)'), findsOneWidget);
      expect(find.text('Para conferir (1)'), findsOneWidget);
      expect(find.text('Linhas recusadas (1)'), findsOneWidget);
      expect(find.textContaining('Nota manual (88) será substituída'), findsOneWidget);

      // Aplica notas (apenas o reconhecido p1)
      await tester.tap(find.byKey(const Key('import_csv_apply_button')));
      await tester.pumpAndSettle();

      // Verificações: p1 atualizado e ratingOverride limpo
      expect(repo.updatedAttrs.keys, ['p1']);
      final applied = repo.updatedAttrs['p1']!;
      expect(applied.pac, 82);
      expect(applied.sho, 78);
      expect(applied.pas, 74);
      expect(applied.dri, 80);
      expect(applied.def, 66);
      expect(applied.phy, 72);
      expect(applied.ratingOverride, isNull);

      // p2 (linha recusada) preservado intacto
      final beto = repo.store.firstWhere((p) => p.id == 'p2');
      expect(beto.communityPac, 60);
      expect(beto.communityRatingOverride, 77);

      // Backup salvo com as notas ANTERIORES antes de aplicar
      final backup = await RatingsBackupStore.readBackup('g1');
      expect(backup, isNotNull);
      final backupPlayers = (backup!['players'] as List).cast<Map>();
      final anaBackup = backupPlayers.firstWhere((p) => p['id'] == 'p1');
      expect(anaBackup['community_pac'], 50);
      expect(anaBackup['community_rating_override'], 88);
    },
  );

  testWidgets('Peladex mostra botão de planilha modelo e compartilha CSV com todos os jogadores', (tester) async {
    _setupViewport(tester);

    String? sharedCsv;
    String? sharedName;

    final repo = _FakePlayersRepo([
      const PlayerModel(id: 'p1', name: 'Ana Clara'),
      const PlayerModel(id: 'p2', name: 'Beto Silva'),
    ]);
    AppServices.instance = _buildServices(
      features: AppFeatures.public(),
      playersRepo: repo,
      isAdmin: true,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: PlayersScreen(
          groupId: 'g1',
          shareTemplateCsvForImport: (csv, name) async {
            sharedCsv = csv;
            sharedName = name;
          },
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('players_more_actions_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Importar notas (.csv)'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('import_csv_template_button')));
    await tester.pumpAndSettle();

    expect(sharedName, 'modelo_notas_peladex.csv');
    expect(sharedCsv, contains('jogador,pac,sho,pas,dri,def,phy'));
    expect(sharedCsv, contains('Ana Clara,,,,,,'));
    expect(sharedCsv, contains('Beto Silva,,,,,,'));
  });

  testWidgets('menu Importar notas (.csv) fica escondido para não-admin e no site readonly', (tester) async {
    _setupViewport(tester);

    final repo = _FakePlayersRepo([const PlayerModel(id: 'p1', name: 'Ana')]);

    // Não admin
    AppServices.instance = _buildServices(
      features: AppFeatures.personal(),
      playersRepo: repo,
      isAdmin: false,
    );
    await tester.pumpWidget(const MaterialApp(home: PlayersScreen(groupId: 'g1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('players_more_actions_button')), findsNothing);

    // Site readonly (mesmo com isAdmin true)
    AppServices.instance = _buildServices(
      features: AppFeatures.webReadonly(),
      playersRepo: repo,
      isAdmin: true,
    );
    await tester.pumpWidget(const MaterialApp(home: PlayersScreen(groupId: 'g1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('players_more_actions_button')), findsNothing);
  });
}
