import 'dart:async';
import 'dart:convert';

import 'package:app_do_fut/app/app_features.dart';
import 'package:app_do_fut/data/prefs/prefs_match_history_store.dart';
import 'package:app_do_fut/data/supabase/supabase_match_outbox.dart';
import 'package:app_do_fut/domain/repositories/action_logs_repository.dart';
import 'package:app_do_fut/domain/repositories/match_history_store.dart';
import 'package:app_do_fut/domain/services/match_outbox.dart';
import 'package:app_do_fut/models/action_log_entry.dart';
import 'package:app_do_fut/models/match_model.dart';
import 'package:app_do_fut/screens/history_screen.dart';
import 'package:app_do_fut/services/admin_action_gate.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_app_services.dart';

class _FakeDeviceAuth implements DeviceAuthenticator {
  final bool result;
  _FakeDeviceAuth({this.result = true});

  @override
  Future<bool> isDeviceSupported() async => true;

  @override
  Future<bool> authenticate({required String localizedReason}) async => result;
}

class _RecordingActionLogsRepository implements ActionLogsRepository {
  final List<({String groupId, String action, Map<String, dynamic> details})>
      entries = [];

  @override
  Future<void> log({
    required String groupId,
    required String action,
    String? targetPlayerId,
    Map<String, dynamic> details = const {},
  }) async {
    entries.add((groupId: groupId, action: action, details: details));
  }

  @override
  Future<List<ActionLogEntry>> getLogs(
    String groupId, {
    int limit = 50,
    int offset = 0,
    String? actorId,
    String? action,
  }) async =>
      const [];
}

class _InMemoryMatchesRepository extends StubMatchesRepository {
  final String groupId;
  final List<MatchModel> items;
  final ActionLogsRepository? logs;
  final List<String> deletedIds = [];
  Object? deleteError;
  Future<void> Function(String matchId, MatchModel model)? onSavePendingMatch;

  _InMemoryMatchesRepository({
    required this.groupId,
    required List<MatchModel> initial,
    this.logs,
  }) : items = List<MatchModel>.from(initial);

  @override
  Future<void> savePendingMatch({
    required String matchId,
    required Map<String, dynamic> match,
    required List<Map<String, dynamic>> lineups,
    required List<Map<String, dynamic>> events,
    bool isRetry = false,
  }) async {
    final model = MatchModel(
      id: matchId,
      sessionId: match['session_id']?.toString() ?? '',
      teamAScore: (match['score_red'] as num?)?.toInt() ?? 0,
      teamBScore: (match['score_white'] as num?)?.toInt() ?? 0,
      startTime: DateTime.tryParse(match['played_at']?.toString() ?? ''),
      durationSeconds: (match['duration_seconds'] as num?)?.toInt(),
      lineups: const [],
      events: const [],
    );
    if (onSavePendingMatch != null) {
      await onSavePendingMatch!(matchId, model);
    }
    if (!items.any((m) => m.id == matchId)) {
      items.add(model);
    }
  }

  @override
  Future<List<MatchModel>> getMatchesBySession(String sessionId) async =>
      items.where((m) => m.sessionId == sessionId).toList();

  @override
  Future<void> deleteMatch(String matchId) async {
    if (deleteError != null) throw deleteError!;
    deletedIds.add(matchId);
    final idx = items.indexWhere((m) => m.id == matchId);
    MatchModel? removed;
    if (idx >= 0) {
      removed = items.removeAt(idx);
    }
    if (logs != null) {
      await logs!.log(
        groupId: groupId,
        action: ActionLogsRepository.actionMatchDelete,
        details: {
          'match_id': matchId,
          if (removed != null) ...{
            'session_id': removed.sessionId,
            'score_red': removed.teamAScore,
            'score_white': removed.teamBScore,
          },
        },
      );
    }
  }
}

class _TrackingOutbox implements MatchOutbox, MatchOutboxDeletionGuard {
  final List<String> removedIds = [];
  final SupabaseMatchOutbox _delegate;

  _TrackingOutbox(this._delegate);

  @override
  Future<void> beginDeleteMatch(String matchId) =>
      _delegate.beginDeleteMatch(matchId);

  @override
  void cancelDeleteMatch(String matchId) =>
      _delegate.cancelDeleteMatch(matchId);

  @override
  ValueListenable<int> get pending => _delegate.pending;

  @override
  ValueListenable<int> get failed => _delegate.failed;

  @override
  ValueListenable<String?> get lastError => _delegate.lastError;

  @override
  Future<void> enqueue(Map<String, dynamic> job) => _delegate.enqueue(job);

  @override
  Future<void> flush() => _delegate.flush();

  @override
  Future<void> refreshCounts() => _delegate.refreshCounts();

  @override
  Future<List<Map<String, dynamic>>> failedJobs() => _delegate.failedJobs();

  @override
  Future<void> retryFailed(String matchId) => _delegate.retryFailed(matchId);

  @override
  Future<void> discardFailed(String matchId) =>
      _delegate.discardFailed(matchId);

  @override
  Future<void> removeByMatchId(String matchId) async {
    removedIds.add(matchId);
    await _delegate.removeByMatchId(matchId);
  }
}

class _TrackingHistoryStore implements MatchHistoryStore {
  final PrefsMatchHistoryStore _delegate;
  final List<({String sessionId, String matchId})> removed = [];

  _TrackingHistoryStore(this._delegate);

  @override
  Future<bool> hasSession(String sessionId) => _delegate.hasSession(sessionId);

  @override
  Future<List<Map<String, dynamic>>> readSession(String sessionId) =>
      _delegate.readSession(sessionId);

  @override
  Future<void> appendToSession(
    String sessionId,
    Map<String, dynamic> record,
  ) =>
      _delegate.appendToSession(sessionId, record);

  @override
  Future<void> removeFromSession(String sessionId, String matchId) async {
    removed.add((sessionId: sessionId, matchId: matchId));
    await _delegate.removeFromSession(sessionId, matchId);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const groupId = 'group-ficticio-8';
  const sessionId = 'session-ficticia-8';

  late DeviceAuthenticator originalAuth;

  setUp(() {
    originalAuth = AdminActionGate.instance.authenticator;
    AdminActionGate.instance.authenticator = _FakeDeviceAuth(result: true);
    AdminActionGate.instance.resetFailedAttempts();
    SharedPreferences.setMockInitialValues({});
  });

  tearDown(() {
    AdminActionGate.instance.authenticator = originalAuth;
    AdminActionGate.instance.resetFailedAttempts();
  });

  MatchModel makeMatch(String id, int red, int white, DateTime playedAt) {
    return MatchModel(
      id: id,
      sessionId: sessionId,
      teamAScore: red,
      teamBScore: white,
      startTime: playedAt,
      durationSeconds: 480,
      lineups: const [],
      events: const [],
    );
  }

  test('PrefsMatchHistoryStore.removeFromSession remove apenas a partida alvo',
      () async {
    SharedPreferences.setMockInitialValues({
      PrefsMatchHistoryStore.keyFor(sessionId): jsonEncode([
        {'id': 'm-1', 'scoreRed': 2, 'scoreWhite': 1},
        {'match_id': 'm-2', 'scoreRed': 0, 'scoreWhite': 0},
        {'id': 'm-3', 'scoreRed': 3, 'scoreWhite': 2},
      ]),
    });

    final store = PrefsMatchHistoryStore();
    await store.removeFromSession(sessionId, 'm-2');

    final remaining = await store.readSession(sessionId);
    expect(remaining.length, 2);
    expect(remaining.map((e) => e['id']).toList(), ['m-1', 'm-3']);
  });

  test(
      'SupabaseMatchOutbox.removeByMatchId remove pendente e failed sem tocar nas outras',
      () async {
    SharedPreferences.setMockInitialValues({
      'pending_matches_v1': jsonEncode([
        {
          'match_id': 'm-pendente',
          'match': {'session_id': sessionId},
          'lineups': [],
          'events': [],
        },
        {
          'match_id': 'm-falha',
          'status': 'failed',
          'match': {'session_id': sessionId},
          'lineups': [],
          'events': [],
        },
        {
          'match_id': 'm-fica',
          'match': {'session_id': sessionId},
          'lineups': [],
          'events': [],
        },
      ]),
    });

    final outbox =
        SupabaseMatchOutbox(matchesRepository: StubMatchesRepository());
    await outbox.refreshCounts();
    expect(outbox.pending.value, 2);
    expect(outbox.failed.value, 1);

    await outbox.removeByMatchId('m-pendente');
    expect(outbox.pending.value, 1);
    expect(outbox.failed.value, 1);

    await outbox.removeByMatchId('m-falha');
    expect(outbox.pending.value, 1);
    expect(outbox.failed.value, 0);

    final remaining = await SupabaseMatchOutbox.readAll();
    expect(remaining.map((j) => j['match_id']).toList(), ['m-fica']);
  });

  testWidgets(
      'HistoryScreen: admin apaga 1 partida, limpa outbox e histórico local, registra log e mantém as outras',
      (tester) async {
    final m1 = makeMatch('m-1', 1, 0, DateTime(2027, 1, 1, 10, 0));
    final m2 = makeMatch('m-2', 4, 2, DateTime(2027, 1, 1, 10, 15));

    SharedPreferences.setMockInitialValues({
      PrefsMatchHistoryStore.keyFor(sessionId): jsonEncode([
        {'id': 'm-1', 'scoreRed': 1, 'scoreWhite': 0},
        {'id': 'm-2', 'scoreRed': 4, 'scoreWhite': 2},
      ]),
      'pending_matches_v1': jsonEncode([
        {
          'match_id': 'm-2',
          'match': {'session_id': sessionId, 'group_id': groupId},
          'lineups': [],
          'events': [],
        },
        {
          'match_id': 'm-1',
          'match': {'session_id': sessionId, 'group_id': groupId},
          'lineups': [],
          'events': [],
        },
      ]),
    });

    final logs = _RecordingActionLogsRepository();
    final matchesRepo = _InMemoryMatchesRepository(
      groupId: groupId,
      initial: [m1, m2],
      logs: logs,
    );
    final outbox = _TrackingOutbox(
      SupabaseMatchOutbox(matchesRepository: matchesRepo),
    );
    final historyStore = _TrackingHistoryStore(PrefsMatchHistoryStore());

    setupTestAppServices(
      features: const AppFeatures.personal(),
      matches: matchesRepo,
      permissions: StubPermissionService(adminResult: true),
      outbox: outbox,
      matchHistory: historyStore,
      actionLogs: logs,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: HistoryScreen(
          groupId: groupId,
          tournamentId: sessionId,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Duas partidas visíveis com botão "Apagar partida" (mais recentes primeiro: m-2 é o primeiro).
    final deleteButtons = find.byTooltip('Apagar partida');
    expect(deleteButtons, findsNWidgets(2));

    await tester.tap(deleteButtons.first);
    await tester.pumpAndSettle();

    // Diálogo de confirmação.
    expect(find.text('Apagar partida?'), findsOneWidget);
    expect(
      find.textContaining('A partida 4 x 2 será apagada permanentemente'),
      findsOneWidget,
    );

    await tester.tap(find.widgetWithText(ElevatedButton, 'Apagar partida'));
    await tester.pumpAndSettle();

    // m-2 sumiu; m-1 permanece intacta.
    expect(matchesRepo.deletedIds, ['m-2']);
    expect(matchesRepo.items.map((m) => m.id).toList(), ['m-1']);
    expect(find.byTooltip('Apagar partida'), findsOneWidget);
    expect(find.text('Partida apagada.'), findsOneWidget);

    // Removida do histórico local.
    expect(
      historyStore.removed,
      [(sessionId: sessionId, matchId: 'm-2')],
    );
    final localHistory = await historyStore.readSession(sessionId);
    expect(localHistory.map((e) => e['id']).toList(), ['m-1']);

    // Removida da fila de envio (não volta depois de apagada).
    expect(outbox.removedIds, ['m-2']);
    final remainingOutbox = await SupabaseMatchOutbox.readAll();
    expect(remainingOutbox.map((j) => j['match_id']).toList(), ['m-1']);

    // Ação registrada no ActionLogsRepository.
    expect(logs.entries.length, 1);
    expect(logs.entries.first.groupId, groupId);
    expect(logs.entries.first.action, ActionLogsRepository.actionMatchDelete);
    expect(logs.entries.first.details['match_id'], 'm-2');
  });

  testWidgets(
      'HistoryScreen: se deleteMatch falhar (sem rede), não remove da outbox nem do histórico local',
      (tester) async {
    final m1 = makeMatch('m-1', 2, 1, DateTime(2027, 1, 1, 10, 0));

    SharedPreferences.setMockInitialValues({
      PrefsMatchHistoryStore.keyFor(sessionId): jsonEncode([
        {'id': 'm-1', 'scoreRed': 2, 'scoreWhite': 1},
      ]),
      'pending_matches_v1': jsonEncode([
        {
          'match_id': 'm-1',
          'match': {'session_id': sessionId, 'group_id': groupId},
          'lineups': [],
          'events': [],
        },
      ]),
    });

    final matchesRepo = _InMemoryMatchesRepository(
      groupId: groupId,
      initial: [m1],
    )..deleteError = Exception('Sem conexão.');
    final outbox = _TrackingOutbox(
      SupabaseMatchOutbox(matchesRepository: matchesRepo),
    );
    final historyStore = _TrackingHistoryStore(PrefsMatchHistoryStore());

    setupTestAppServices(
      features: const AppFeatures.personal(),
      matches: matchesRepo,
      permissions: StubPermissionService(adminResult: true),
      outbox: outbox,
      matchHistory: historyStore,
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: HistoryScreen(
          groupId: groupId,
          tournamentId: sessionId,
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Apagar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Apagar partida'));
    await tester.pumpAndSettle();

    expect(outbox.removedIds, isEmpty);
    expect(historyStore.removed, isEmpty);
    expect(matchesRepo.items.length, 1);
    expect(find.textContaining('Erro ao apagar partida'), findsOneWidget);
  });

  testWidgets('HistoryScreen: não-admin (pessoal) não vê "Apagar partida"',
      (tester) async {
    final m1 = makeMatch('m-1', 2, 1, DateTime(2027, 1, 1, 10, 0));
    setupTestAppServices(
      features: const AppFeatures.personal(),
      matches: StubMatchesRepository(matches: [m1]),
      permissions: StubPermissionService(adminResult: false),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: HistoryScreen(
          groupId: groupId,
          tournamentId: sessionId,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Apagar partida'), findsNothing);
    expect(find.byTooltip('Editar partida'), findsNothing);
  });

  testWidgets('HistoryScreen: site (webReadonly) não vê "Apagar partida"',
      (tester) async {
    final m1 = makeMatch('m-1', 2, 1, DateTime(2027, 1, 1, 10, 0));
    setupTestAppServices(
      features: const AppFeatures.webReadonly(),
      matches: StubMatchesRepository(matches: [m1]),
      permissions: StubPermissionService(adminResult: true),
    );

    await tester.pumpWidget(
      const MaterialApp(
        home: HistoryScreen(
          groupId: groupId,
          tournamentId: sessionId,
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byTooltip('Apagar partida'), findsNothing);
    expect(find.byTooltip('Editar partida'), findsNothing);
  });

  testWidgets(
      'HistoryScreen: apagar partida enquanto flush envia ela aguarda o envio terminar antes do deleteMatch (não regrava)',
      (tester) async {
    final m1 = makeMatch('m-1', 2, 1, DateTime(2027, 1, 1, 10, 0));

    SharedPreferences.setMockInitialValues({
      PrefsMatchHistoryStore.keyFor(sessionId): jsonEncode([
        {'id': 'm-1', 'scoreRed': 2, 'scoreWhite': 1},
      ]),
      'pending_matches_v1': jsonEncode([
        {
          'match_id': 'm-1',
          'match': {
            'session_id': sessionId,
            'group_id': groupId,
            'score_red': 2,
            'score_white': 1,
            'played_at': DateTime(2027, 1, 1, 10, 0).toIso8601String(),
            'duration_seconds': 480,
          },
          'lineups': [],
          'events': [],
        },
      ]),
    });

    final saveStarted = Completer<void>();
    final allowSaveFinish = Completer<void>();

    final matchesRepo = _InMemoryMatchesRepository(
      groupId: groupId,
      initial: [m1],
    )..onSavePendingMatch = (matchId, model) async {
        if (matchId == 'm-1') {
          if (!saveStarted.isCompleted) saveStarted.complete();
          await allowSaveFinish.future;
        }
      };

    final rawOutbox = SupabaseMatchOutbox(matchesRepository: matchesRepo);
    final outbox = _TrackingOutbox(rawOutbox);
    final historyStore = _TrackingHistoryStore(PrefsMatchHistoryStore());

    setupTestAppServices(
      features: const AppFeatures.personal(),
      matches: matchesRepo,
      permissions: StubPermissionService(adminResult: true),
      outbox: outbox,
      matchHistory: historyStore,
    );

    // Inicia o flush em segundo plano — fica bloqueado no POST de m-1.
    final flushFuture = rawOutbox.flush();
    await saveStarted.future;

    await tester.pumpWidget(
      const MaterialApp(
        home: HistoryScreen(
          groupId: groupId,
          tournamentId: sessionId,
        ),
      ),
    );
    await tester.pumpAndSettle();

    // Admin confirma a exclusão de m-1 enquanto savePendingMatch('m-1') ainda está em andamento.
    await tester.tap(find.byTooltip('Apagar partida'));
    await tester.pumpAndSettle();
    await tester.tap(find.widgetWithText(ElevatedButton, 'Apagar partida'));
    await tester.pump();

    // Enquanto o POST estiver em andamento, deleteMatch ainda NÃO deve ter rodado.
    expect(matchesRepo.deletedIds, isEmpty,
        reason: 'deleteMatch deve esperar o envio em andamento terminar');

    // Libera o POST no servidor (que regrava m-1 no repositório em memória).
    allowSaveFinish.complete();
    await flushFuture;
    await tester.pumpAndSettle();

    // Depois que o POST terminou, deleteMatch rodou e apagou definitivamente.
    expect(matchesRepo.deletedIds, ['m-1']);
    expect(matchesRepo.items, isEmpty,
        reason: 'm-1 não pode reaparecer no servidor após o delete');
    expect(rawOutbox.pending.value, 0);
    final remaining = await SupabaseMatchOutbox.readAll();
    expect(remaining, isEmpty);
  });
}
