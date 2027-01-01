import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/app/app_services.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/models/player_badge_model.dart';
import 'package:app_do_fut/models/player_model.dart';
import 'package:app_do_fut/screens/match_screen.dart';
import 'package:app_do_fut/screens/players_screen.dart';
import 'package:app_do_fut/services/session_confirmed_store.dart';
import 'package:app_do_fut/services/whatsapp_alias_store.dart';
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
  final List<String> createdNames = [];
  int _nextId = 100;

  _FakePlayersRepo(this.store);

  @override
  Future<List<PlayerModel>?> getCachedPlayersByGroup(String groupId) async =>
      [...store];

  @override
  Future<List<PlayerModel>> getPlayersByGroup(String groupId) async =>
      [...store];

  @override
  Future<PlayerModel> createGhostPlayer({
    required String groupId,
    required String name,
    String? avatarUrl,
    List<PlayerBadgeModel> badges = const [],
  }) async {
    createdNames.add(name);
    final model = PlayerModel(
      id: 'new_${_nextId++}',
      name: name,
      icon: avatarUrl,
    );
    store.add(model);
    return model;
  }

  @override
  Future<PlayerModel> setGoalSound({
    required String playerId,
    required String? audioFileName,
    String? groupId,
  }) async =>
      store.firstWhere(
        (p) => p.id == playerId,
        orElse: () => PlayerModel(id: playerId, name: ''),
      );
}

class _AdminPermissionService extends StubPermissionService {
  @override
  Future<bool> isAdmin(String groupId) async => true;
}

AppServices _buildServices({
  required AppFeatures features,
  required _FakePlayersRepo playersRepo,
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
      permissions: _AdminPermissionService(),
      outbox: _NoopOutbox(),
      matchHistory: StubMatchHistoryStore(),
      customBadges: StubCustomBadgesRepository(),
    );

void _setupViewport(WidgetTester tester) {
  tester.view.physicalSize = const Size(1080, 2400);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

void main() {
  testWidgets(
      'MatchScreen: colar lista salva confirmados, chegada marca ordem e em lote',
      (tester) async {
    _setupViewport(tester);
    final fakeRepo = _FakePlayersRepo([
      PlayerModel(id: 'p1', name: 'Ana'),
      PlayerModel(id: 'p2', name: 'Beto'),
      PlayerModel(id: 'p3', name: 'Caio'),
      PlayerModel(id: 'p4', name: 'Dani'),
    ]);
    AppServices.instance = _buildServices(
      features: AppFeatures.public(),
      playersRepo: fakeRepo,
    );

    SharedPreferences.setMockInitialValues({
      'players_g1': jsonEncode([
        {'id': 'p1', 'name': 'Ana', 'rating': 6.0, 'overall': 60},
        {'id': 'p2', 'name': 'Beto', 'rating': 6.0, 'overall': 60},
        {'id': 'p3', 'name': 'Caio', 'rating': 6.0, 'overall': 60},
        {'id': 'p4', 'name': 'Dani', 'rating': 6.0, 'overall': 60},
      ]),
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentId: 's1',
          tournamentName: 'Pelada Teste',
          totalPlayers: 2,
          groupId: 'g1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Abre FAB -> Adicionar jogadores -> duas abas
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    expect(find.byKey(const Key('add_players_tab_paste')), findsOneWidget);
    expect(find.byKey(const Key('add_players_tab_pick')), findsOneWidget);

    // Cola lista com Ana, Beto, Caio e Dani como suplente
    await tester.enterText(
      find.byKey(const Key('whatsapp_list_input_field')),
      'Futsal Teste\n09:00 as 11:00\n1. Ana\n2.\n3. Beto✅\n4. Caio\n\nSuplentes\n1. Dani',
    );
    await tester.tap(find.byKey(const Key('whatsapp_parse_list_button')));
    await tester.pumpAndSettle();

    expect(find.text('4 reconhecidos'), findsOneWidget);
    expect(find.text('Lista principal (3)'), findsOneWidget);
    expect(find.text('Suplentes (1)'), findsOneWidget);

    // Salva como confirmados (véspera) — Dani (suplente) está desmarcado
    await tester.tap(find.byKey(const Key('add_players_save_confirmed_button')));
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    final savedConfirmed = SessionConfirmedStore.readFromPrefs(prefs, 's1');
    expect(savedConfirmed.map((p) => p['id']).toList(), ['p1', 'p2', 'p3']);

    // Chegada individual: toca em Beto primeiro -> Beto entra na fila
    expect(find.text('Confirmados (3)'), findsOneWidget);
    await tester.tap(find.byKey(const Key('confirmed_player_chip_p2')));
    await tester.pumpAndSettle();

    final presentAfterOne =
        jsonDecode(prefs.getString('present_players_s1')!) as List;
    expect(presentAfterOne.map((p) => p['id']).toList(), ['p2']);
    expect(find.text('Confirmados (2)'), findsOneWidget);

    // "Chegaram juntos": seleciona Ana e Caio de uma vez
    await tester.tap(find.byKey(const Key('confirmed_multi_select_button')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmed_player_chip_p1')));
    await tester.tap(find.byKey(const Key('confirmed_player_chip_p3')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('confirmed_batch_arrive_button')));
    await tester.pumpAndSettle();

    final presentAfterBatch =
        jsonDecode(prefs.getString('present_players_s1')!) as List;
    expect(presentAfterBatch.map((p) => p['id']).toList(), ['p2', 'p1', 'p3']);
  });

  testWidgets(
      'Criar jogador na hora: esconde som de gol no Peladex e cria entrando na pelada',
      (tester) async {
    _setupViewport(tester);
    final fakeRepo = _FakePlayersRepo([
      PlayerModel(id: 'p1', name: 'Ana'),
    ]);
    AppServices.instance = _buildServices(
      features: AppFeatures.public(),
      playersRepo: fakeRepo,
    );

    SharedPreferences.setMockInitialValues({
      'players_g1': jsonEncode([
        {'id': 'p1', 'name': 'Ana', 'rating': 6.0, 'overall': 60},
      ]),
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentId: 's2',
          tournamentName: 'Pelada Publica',
          totalPlayers: 2,
          groupId: 'g1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('add_players_quick_create_button')));
    await tester.pumpAndSettle();

    // Peladex agora mostra som de gol local (assets/audio)
    expect(
      find.byKey(const Key('quick_create_goal_sound_button')),
      findsOneWidget,
    );

    // Tenta nome duplicado
    await tester.enterText(
      find.byKey(const Key('quick_create_player_name_field')),
      'ana',
    );
    await tester.tap(find.byKey(const Key('quick_create_player_save_button')));
    await tester.pumpAndSettle();
    expect(
      find.text('Já existe um jogador com esse nome no grupo.'),
      findsOneWidget,
    );

    // Nome novo válido cria e já entra na pelada
    await tester.enterText(
      find.byKey(const Key('quick_create_player_name_field')),
      'Eva',
    );
    await tester.tap(find.byKey(const Key('quick_create_player_save_button')));
    await tester.pumpAndSettle();

    expect(fakeRepo.createdNames, ['Eva']);
    final prefs = await SharedPreferences.getInstance();
    final present = jsonDecode(prefs.getString('present_players_s2')!) as List;
    expect(present.map((p) => p['name']).toList(), ['Eva']);
  });

  testWidgets(
      'Criar jogador na hora mostra som de gol no app pessoal', (tester) async {
    _setupViewport(tester);
    final fakeRepo = _FakePlayersRepo([
      PlayerModel(id: 'p1', name: 'Ana'),
    ]);
    AppServices.instance = _buildServices(
      features: AppFeatures.personal(),
      playersRepo: fakeRepo,
    );

    SharedPreferences.setMockInitialValues({
      'players_g1': jsonEncode([
        {'id': 'p1', 'name': 'Ana', 'rating': 6.0, 'overall': 60},
      ]),
    });

    await tester.pumpWidget(
      const MaterialApp(
        home: MatchScreen(
          tournamentId: 's3',
          tournamentName: 'Pelada Pessoal',
          totalPlayers: 2,
          groupId: 'g1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Adicionar'));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('add_players_quick_create_button')));
    await tester.pumpAndSettle();

    expect(
      find.byKey(const Key('quick_create_goal_sound_button')),
      findsOneWidget,
    );
  });

  testWidgets('PlayersScreen: Colar lista cadastra apenas novos confirmados',
      (tester) async {
    _setupViewport(tester);
    final fakeRepo = _FakePlayersRepo([
      PlayerModel(id: 'p1', name: 'Ana'),
    ]);
    AppServices.instance = _buildServices(
      features: AppFeatures.public(),
      playersRepo: fakeRepo,
    );
    SharedPreferences.setMockInitialValues({});

    await tester.pumpWidget(
      const MaterialApp(
        home: PlayersScreen(groupId: 'g1'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('players_paste_list_button')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('whatsapp_list_input_field')),
      '1. Ana\n2. Bruno\n3. Clara',
    );
    await tester.tap(find.byKey(const Key('whatsapp_parse_list_button')));
    await tester.pumpAndSettle();

    expect(find.text('1 reconhecidos'), findsOneWidget);
    expect(find.text('2 não encontrados'), findsOneWidget);
    expect(fakeRepo.createdNames, isEmpty);

    await tester.tap(find.byKey(const Key('whatsapp_roster_confirm_button')));
    await tester.pumpAndSettle();

    expect(fakeRepo.createdNames, ['Bruno', 'Clara']);
    final aliases = await WhatsappAliasStore.read('g1');
    expect(aliases, isEmpty);
  });
}
